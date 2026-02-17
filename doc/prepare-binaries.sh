#!/bin/bash
set -e

VERSION_KOPIA="0.22.3"
VERSION_RCLONE="1.72.1"
ARCH="arm64"

mkdir -p dist

# Kopia
KOPIA_ARCH="kopia-${VERSION_KOPIA}-linux-${ARCH}"
curl -fSL -o /tmp/kopia.tar.gz "https://github.com/kopia/kopia/releases/download/v${VERSION_KOPIA}/${KOPIA_ARCH}.tar.gz"
if [ ! -f /tmp/kopia.tar.gz ]; then
    echo "ERROR: Kopia download failed"
    exit 1
fi
tar -xzf /tmp/kopia.tar.gz -C /tmp
cp "/tmp/${KOPIA_ARCH}/kopia" dist/kopia
chmod 755 dist/kopia

# Rclone
RCLONE_ARCH="rclone-v${VERSION_RCLONE}-linux-${ARCH}"
curl -fSL -o /tmp/rclone.zip "https://github.com/rclone/rclone/releases/download/v${VERSION_RCLONE}/${RCLONE_ARCH}.zip"
if [ ! -f /tmp/rclone.zip ]; then
    echo "ERROR: Rclone download failed"
    exit 1
fi
unzip /tmp/rclone.zip -d /tmp
cp "/tmp/${RCLONE_ARCH}/rclone" dist/rclone
chmod 755 dist/rclone

# Cleanning
[ -d "/tmp/${KOPIA_ARCH}" ] && rm -rf "/tmp/${KOPIA_ARCH}"
[ -d "/tmp/${RCLONE_ARCH}" ] && rm -rf "/tmp/${RCLONE_ARCH}"
[ -f /tmp/kopia.tar.gz ] && rm -f /tmp/kopia.tar.gz
[ -f /tmp/rclone.zip ] && rm -f /tmp/rclone.zip
