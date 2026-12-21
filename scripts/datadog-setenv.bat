@echo off
rem Datadog Java tracer configuration for the local CUBA Tomcat.

set "CATALINA_OPTS=%CATALINA_OPTS% -javaagent:C:\datadog\dd-java-agent.jar"

set "DD_SERVICE=java-cuba-demo"
set "DD_ENV=dev"
set "DD_VERSION=0.1"

set "DD_LOGS_INJECTION=true"
set "DD_TRACE_AGENT_URL=http://localhost:8126"