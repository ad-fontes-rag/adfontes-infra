FROM eclipse-temurin:27-jdk@sha256:aa7488aba88894cbf34bd8f278353741e7382aaa8e53599a21b74dde45bf5351 AS jdk
FROM node:26.15.1-bookworm-slim@sha256:91800df00693b328158b9ed5ed77eb28d63afdba500fed37789eed57dc17e214 AS build
COPY --from=jdk /opt/java/openjdk /opt/java/openjdk
ENV JAVA_HOME=/opt/java/openjdk
WORKDIR /workspace
COPY . .
RUN --mount=type=cache,target=/root/.gradle --mount=type=cache,target=/root/.npm \
    ./gradlew --no-daemon :backend:bootJar && "$JAVA_HOME/bin/javac" -d /probe infra/Readiness.java

# Docker initializes an empty named volume from this private, app-owned directory.
RUN install -d -m 0700 /storage/documents

FROM eclipse-temurin:27-jre@sha256:e75a6c838b4ae25e225bd1c3d9cec1e705a2f451ab766b14315b93882623267d AS jre
# Keep only the JRE from the Temurin distribution.

FROM gcr.io/distroless/cc-debian13:nonroot@sha256:147226966a55b5d45e282d5c504872f2b0abcc2ef2a3a7eba44f8e175f872bdd
COPY --from=jre /opt/java/openjdk /opt/java/openjdk
ENV PATH=/opt/java/openjdk/bin:$PATH
LABEL org.opencontainers.image.title="Ad Fontes" \
      org.opencontainers.image.source="https://github.com/ad-fontes-rag/adfontes" \
      org.opencontainers.image.description="A modular Java RAG application for tracing answers back to source documents."
WORKDIR /app
COPY --from=build /workspace/backend/build/libs/adfontes.jar .
COPY --from=build /probe/Readiness.class .
COPY --from=build --chown=10001:10001 /storage/ /var/lib/adfontes/
ENV ADFONTES_DOCUMENT_STORAGE_PATH=/var/lib/adfontes/documents
USER 10001:10001
EXPOSE 8080
STOPSIGNAL SIGTERM
HEALTHCHECK --interval=10s --timeout=6s --start-period=60s --retries=5 CMD ["java","-Xmx32m","-cp","/app","Readiness"]
ENTRYPOINT ["java","-XX:MaxRAMPercentage=65","-XX:+ExitOnOutOfMemoryError","-jar","/app/adfontes.jar"]
