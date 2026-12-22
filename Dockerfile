FROM eclipse-temurin:8-jdk AS build
WORKDIR /workspace

# Copy gradle wrapper and configuration files first to leverage Docker layer caching
COPY gradlew \
    gradlew.bat \
    settings.gradle \
    build.gradle \
    ./

# Copy module build files (if they exist)
COPY modules/core/build.gradle ./modules/core/
COPY modules/global/build.gradle ./modules/global/
COPY modules/web/build.gradle ./modules/web/

# Run dependency download (this layer will be cached unless dependencies change)
RUN sed -i 's/\r$//' gradlew \
    && chmod +x gradlew \
    && ./gradlew --no-daemon dependencies --no-build

# Now copy the rest of the source code
COPY . .

# Run the actual build
RUN sed -i 's/\r$//' gradlew \
    && chmod +x gradlew \
    && ./gradlew --no-daemon clean :app-core:deploy :app-web:deploy

FROM tomcat:8.5.99-jre8-temurin
ARG DD_JAVA_TRACER_VERSION=1
ADD https://dtdg.co/java-tracer-v${DD_JAVA_TRACER_VERSION} /usr/local/tomcat/dd-java-agent.jar
ENV CATALINA_OPTS="-Xms256m -Xmx1024m -Djava.awt.headless=true" \
    JAVA_OPTS="-Djava.awt.headless=true" \
    JAVA_TOOL_OPTIONS="-javaagent:/usr/local/tomcat/dd-java-agent.jar"
WORKDIR /usr/local/tomcat
COPY --from=build /workspace/deploy/tomcat/webapps/app/ /usr/local/tomcat/webapps/app/
COPY --from=build /workspace/deploy/tomcat/webapps/app-core/ /usr/local/tomcat/webapps/app-core/
COPY --from=build /workspace/deploy/tomcat/shared/lib/ /usr/local/tomcat/shared/lib/
COPY --from=build /workspace/deploy/tomcat/lib/ /usr/local/tomcat/lib/
RUN sed -i 's|^shared.loader=.*|shared.loader=${catalina.home}/shared/lib/*.jar|' /usr/local/tomcat/conf/catalina.properties \
    && rm -rf /usr/local/tomcat/webapps/ROOT/* \
    && mkdir -p /usr/local/tomcat/data
COPY welcome/ /usr/local/tomcat/webapps/ROOT/

EXPOSE 8080
CMD ["catalina.sh", "run"]
