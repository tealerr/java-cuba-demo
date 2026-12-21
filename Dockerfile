FROM eclipse-temurin:8-jdk AS build
WORKDIR /workspace

COPY . .
RUN sed -i 's/\r$//' gradlew \
    && chmod +x gradlew \
    && ./gradlew --no-daemon clean :app-core:deploy :app-web:deploy

FROM tomcat:8.5.99-jre8-temurin
ENV CATALINA_OPTS="-Xms256m -Xmx1024m -Djava.awt.headless=true" \
    JAVA_OPTS="-Djava.awt.headless=true"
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
