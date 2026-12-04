# syntax=docker/dockerfile:1
FROM node:24-bookworm-slim AS frontend
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY resources ./resources
RUN npm run build

FROM dart:3.14.2-sdk AS build
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN dart pub get --enforce-lockfile
COPY . .
RUN dart build cli --target=bin/artisan.dart --output=build/artisan

FROM debian:trixie-slim AS runtime
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates libgcc-s1 libstdc++6 curl \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 10001 app && useradd --uid 10001 --gid app --no-create-home app
WORKDIR /app
COPY --from=build /app/build/artisan/bundle ./artisan
COPY --from=frontend /app/public ./public
RUN mkdir -p /app/storage/private /app/storage/database && chown -R app:app /app/storage
USER 10001:10001
ENV APP_ENV=production HOST=0.0.0.0 PORT=8080 HTTP_WORKERS=2 \
    HTTP_SHUTDOWN_TIMEOUT_MS=30000 DB_CONNECTION=disabled \
    STORAGE_PRIVATE_PATH=/app/storage/private METRICS_PORT=9090
EXPOSE 8080
STOPSIGNAL SIGTERM
HEALTHCHECK --interval=20s --timeout=3s --start-period=10s --retries=3 \
    CMD curl --fail --silent http://127.0.0.1:8080/up || exit 1
ENTRYPOINT ["/app/artisan/bin/artisan"]
CMD ["serve"]
