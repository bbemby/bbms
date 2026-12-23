# syntax=docker/dockerfile:1
FROM debian:bookworm-slim

ARG TARGETARCH=amd64
LABEL org.opencontainers.image.title="bbms" \
      org.opencontainers.image.version="v1.10.0" \
      org.opencontainers.image.source="https://github.com/bbemby/bbms" \
      org.opencontainers.image.description="BBMS - self-hosted media library and streaming server"

# Runtime dependencies: ffmpeg/ffprobe for media probing, CA certificates for outbound scrapers, libstdc++.
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates ffmpeg libstdc++6 \
    && rm -rf /var/lib/apt/lists/* \
    && useradd -m -u 1000 bbms

WORKDIR /app

# 可执行程序作为 Release 附件提供；Docker 会直接下载并校验。
ARG BBMS_BINARY_URL=https://github.com/bbemby/bbms/releases/download/v1.10.0/bbms.gz
ADD ${BBMS_BINARY_URL} /tmp/bbms.gz
RUN gzip -dc /tmp/bbms.gz > /app/bbms && rm -f /tmp/bbms.gz && chmod 0755 /app/bbms
COPY runtime/migrations/ /app/migrations/
RUN mkdir -p /app/data/logs /app/data/cache/images /app/data/update \
    && chown -R bbms:bbms /app/data

RUN printf '#!/bin/sh\nmkdir -p /app/data/logs /app/data/cache/images /app/data/update 2>/dev/null\nexec /app/bbms "$@"\n' > /app/entrypoint.sh \
    && chmod +x /app/entrypoint.sh

ENV SERVER_NAME=bbms \
    DATA_DIR=/app/data \
    PORT=8961
VOLUME ["/app/data"]
EXPOSE 8961/tcp
USER 1000:1000
HEALTHCHECK --interval=60s --timeout=5s --start-period=120s --retries=3 CMD ["/app/bbms", "healthcheck"]
ENTRYPOINT ["/app/entrypoint.sh"]
