ARG BUILD_FROM=ghcr.io/home-assistant/amd64-base:3.19
FROM ${BUILD_FROM}

# Install curl, jq, and cloudflared
RUN apk add --no-cache curl jq

# Download cloudflared — pick the right binary for the container arch
ARG BUILD_ARCH=amd64
RUN set -eux; \
    case "${BUILD_ARCH}" in \
        amd64)   CF_ARCH="amd64"   ;; \
        aarch64) CF_ARCH="arm64"   ;; \
        armv7)   CF_ARCH="arm"     ;; \
        *)       echo "Unsupported arch: ${BUILD_ARCH}" && exit 1 ;; \
    esac; \
    curl -fsSL \
        "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${CF_ARCH}" \
        -o /usr/local/bin/cloudflared; \
    chmod +x /usr/local/bin/cloudflared

COPY run.sh /run.sh
RUN chmod +x /run.sh

CMD ["/run.sh"]
