# syntax=docker/dockerfile:1

FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build-env
WORKDIR /src

# Restore in its own layer, so editing a source file does not re-download every package.
COPY WebStats/WebStats.csproj WebStats/
RUN dotnet restore WebStats/WebStats.csproj

COPY . ./
RUN dotnet publish WebStats/WebStats.csproj -c Release -o /app/out --no-restore

# Build runtime image.
# Alpine rather than the Debian default: busybox ships the wget used by the health check below.
# The Debian image has neither wget nor curl.
FROM mcr.microsoft.com/dotnet/aspnet:10.0-alpine
WORKDIR /app
COPY --from=build-env /app/out .

# The base image listens on 8080. The deployment and the health check use 5000.
ENV ASPNETCORE_HTTP_PORTS=5000
EXPOSE 5000

ENV DATABASE_HOST=
ENV DATABASE_NAME=
ENV DATABASE_USER=
ENV DATABASE_PASSWORD=

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:5000/health || exit 1

# Nothing is written to disk, so /app stays owned by root and read only to the app.
# The base image ships the non-root user "app" and its uid in APP_UID.
USER $APP_UID

ENTRYPOINT ["dotnet", "WebStats.dll"]
