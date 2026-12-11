FROM ubuntu:resolute

ENV DEBIAN_FRONTEND="noninteractive" TZ="Europe/Berlin"

# Version of the official pCloud console client (https://github.com/pCloud/console-client).
# Renovate keeps this up to date (previews and stable releases).
# renovate: datasource=github-releases depName=pCloud/console-client versioning=regex:^v(?<major>\d+)\.(?<minor>\d+)\.(?<patch>\d+)(?:-preview-(?<prerelease>\d+))?$
ARG PCLOUD_VERSION=v3.0.0-preview-06
ARG TARGETARCH
ARG TARGETVARIANT

RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends ca-certificates curl fuse3 libfuse2t64 libssl3t64 libudev1 zlib1g && \
    case "${TARGETARCH}${TARGETVARIANT}" in \
      amd64*) ASSET=amd64 ;; \
      arm64*) ASSET=arm64 ;; \
      armv7|arm) ASSET=armhf ;; \
      *) echo "unsupported platform: ${TARGETARCH}${TARGETVARIANT}" >&2; exit 1 ;; \
    esac && \
    curl -fsSL -o /usr/local/bin/pcloud-cli \
      "https://github.com/pCloud/console-client/releases/download/${PCLOUD_VERSION}/pcloud-cli-linux-${ASSET}" && \
    chmod 755 /usr/local/bin/pcloud-cli && \
    apt-get purge -y curl && apt-get autoremove -y && \
    rm -rf /var/lib/apt/lists/* && \
    pcloud-cli --version

COPY start.sh /start.sh
RUN chmod 755 /start.sh

CMD ["/start.sh"]
