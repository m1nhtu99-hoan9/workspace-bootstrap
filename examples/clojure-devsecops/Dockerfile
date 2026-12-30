# syntax=docker/dockerfile:1.7

# --- Stage 1: Build uberjar ---
# Pin immutable digest via `docker buildx imagetools inspect` and let Renovate update under 5-day cooldown.
FROM clojure:temurin-21-tools-deps-bookworm-slim@sha256:0000000000000000000000000000000000000000000000000000000000000000 AS builder

WORKDIR /build

# Cache dependency resolution separately from application source
COPY deps.edn build.clj ./
RUN --mount=type=cache,target=/root/.m2 \
    clojure -P && clojure -P -T:build

COPY src ./src
COPY resources ./resources

RUN --mount=type=cache,target=/root/.m2 \
    clojure -T:build uber

# --- Stage 2: Minimal, non-root, read-only compatible runtime ---
# Distroless Java 21 nonroot: UID/GID 65532, no shell, no apt, no curl
FROM gcr.io/distroless/java21-debian12:nonroot@sha256:0000000000000000000000000000000000000000000000000000000000000000 AS runtime

WORKDIR /app

COPY --from=builder --chown=65532:65532 /build/target/app.jar /app/app.jar

USER 65532:65532

EXPOSE 8080

# -XX:-UsePerfData avoids writes to /tmp/hsperfdata_* on read-only rootfs.
# Mount /tmp as tmpfs/emptyDir at runtime if libraries need scratch space.
ENTRYPOINT ["java", \
            "-XX:MaxRAMPercentage=75.0", \
            "-XX:+ExitOnOutOfMemoryError", \
            "-XX:-UsePerfData", \
            "-Djava.io.tmpdir=/tmp", \
            "-jar", "/app/app.jar"]
