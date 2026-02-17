FROM golang:latest AS build

RUN apt-get update && apt-get install -y \
    git \
    make \
    node-gyp \
    python3 \
    build-essential \
    unzip \
    curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src

# Installer Node.js
RUN curl -fsSL https://deb.nodesource.com/setup_lts.x | bash - && \
    apt-get install -y nodejs && \
    rm -rf /var/lib/apt/lists/*

# arch # ou "amd64" ou "arm64"
ARG ARCH="arm64"

# Rclone
ARG VERSION_RCLONE="1.72.1"
RUN mkdir -p dist && \
    RCLONE_ARCH="rclone-v${VERSION_RCLONE}-linux-${ARCH}" && \
    curl -fSL -o /tmp/rclone.zip "https://github.com/rclone/rclone/releases/download/v${VERSION_RCLONE}/${RCLONE_ARCH}.zip" && \
    unzip /tmp/rclone.zip -d /tmp && \
    cp "/tmp/${RCLONE_ARCH}/rclone" dist/rclone && \
    chmod 755 dist/rclone && \
    rm -rf "/tmp/${RCLONE_ARCH}" /tmp/rclone.zip

ARG KOPIA_SOURCE="tag"
ARG VERSION_KOPIA="0.22.3" 
ARG KOPIA_PATCH_BRANCH="features/secrets-files-support"
ARG KOPIA_BUILD_TAGS="ui"

# Kopia : 4 modes possibles

WORKDIR /src/kopia
RUN case "${KOPIA_SOURCE}" in \
    "tag") \
        git clone https://github.com/kopia/kopia . && \
        git checkout "v${VERSION_KOPIA}" ;; \
    "branch") \
        git clone -b "${KOPIA_PATCH_BRANCH}" https://github.com/kopia/kopia . ;; \
    "commit") \
        git clone https://github.com/kopia/kopia . && \
        git checkout "${VERSION_KOPIA}" ;; \
    *) \
        git clone https://github.com/kopia/kopia . ;; \
    esac && \
    make install

COPY kopia-secrets-files-support.patch /src
RUN git apply /src/kopia-secrets-files-support.patch && \
    make install
# RUN make KOPIA_VERSION_NO_PREFIX="${VERSION_KOPIA}" \
#         GITHUB_REPOSITORY="kopia/kopia-dev" \
#         KOPIA_BUILD_TAGS="${KOPIA_BUILD_TAGS}" \
#         KOPIA_BUILD_FLAGS="-trimpath -gcflags='all=-N -l' -ldflags '-s'" \
#         install



FROM debian:13-slim

ARG DEBIAN_FRONTEND="noninteractive"
RUN apt-get update && \
    apt-get upgrade -y --with-new-pkgs && \
    apt-get install -y --no-install-recommends \
        fuse3 \
        ca-certificates \
        curl \
        tzdata \
        sshfs \
        gosu \
        openssl && \
    apt-get clean autoclean -y && \
    apt-get autoremove -y && \
    rm -rf /var/lib/apt/* /var/lib/cache/* /var/lib/log/* \
        /var/tmp/* /usr/share/doc/ /usr/share/man/ /usr/share/locale/ \
        /root/.cache /root/.local /root/.gnupg /root/.config /tmp/* && \
    echo '[[ -f "${BASH_ENV}" ]] && source "${BASH_ENV}"' >> /etc/bash.bashrc

# COPY dist/kopia /usr/local/bin/kopia
COPY --from=build /go/bin/kopia /usr/local/bin/kopia
COPY --from=build /src/dist/rclone /usr/local/bin/rclone
RUN chmod +x /usr/local/bin/kopia /usr/local/bin/rclone

ENV TERM="xterm-256color" \
    LC_ALL="C.UTF-8" \
    KOPIA_CONFIG_PATH=/app/config/repository.config \
    KOPIA_LOG_DIR=/app/logs \
    KOPIA_CACHE_DIRECTORY=/app/cache \
    KOPIA_SSL_CERTS_DIR=/app/ssl-certs \
    KOPIA_PERSIST_CREDENTIALS_ON_CONNECT=false \
    KOPIA_CHECK_FOR_UPDATES=false \
    RCLONE_CONFIG=/app/rclone/rclone.conf \
    BASH_ENV=/app/shared-env/env.sh \
    KOPIA_SERVER_CFG__TLS_GENERATE_CERT=true \
    KOPIA_SERVER_CFG__TLS_CERT_FILE=/app/ssl-certs/fullchain.pem \
    KOPIA_SERVER_CFG__TLS_KEY_FILE=/app/ssl-certs/privkey.pem

COPY banner-asciiart.txt /banner-asciiart.txt
COPY entrypoint-v2.0.sh /entrypoint-v2.0.sh
RUN chmod +x /entrypoint-v2.0.sh

WORKDIR /app

ENTRYPOINT ["/entrypoint.sh"]
CMD ["kopia", "--help"]



# #!/bin/bash
# # build/build.sh
# cd "$(dirname "$0")"

# KOPIA_VER=${1:-0.22.3}
# ARCH=${2:-arm64}
# MODE=${3:-tag}

# docker build \
#   --build-arg KOPIA_SOURCE=$MODE \
#   --build-arg VERSION_KOPIA=$KOPIA_VER \
#   --build-arg KOPIA_PATCH_BRANCH=features/secrets-files-support \
#   --build-arg ARCH=$ARCH \
#   -f Dockerfile-multi -t kopia-patch:${ARCH}-${KOPIA_VER} .