#!/bin/bash
set -e

# Mountpoint (PCLOUD_MOUNT is the old name and still accepted)
MOUNTPOINT="${PCLOUD_MOUNTPOINT:-${PCLOUD_MOUNT:-/data}}"

# Auth token: PCLOUD_AUTH_TOKEN or PCLOUD_AUTH_TOKEN_FILE
TOKEN="${PCLOUD_AUTH_TOKEN:-}"
if [ -z "${TOKEN}" ] && [ -n "${PCLOUD_AUTH_TOKEN_FILE:-}" ]; then
  TOKEN="$(cat "${PCLOUD_AUTH_TOKEN_FILE}")"
fi

# Crypto password: PCLOUD_CRYPTO_PASS, PCLOUD_CRYPTO_PASS_FILE (PCLOUD_CRYPT is the old name)
CRYPTO_PASS="${PCLOUD_CRYPTO_PASS:-${PCLOUD_CRYPT:-}}"
if [ -z "${CRYPTO_PASS}" ] && [ -n "${PCLOUD_CRYPTO_PASS_FILE:-}" ]; then
  CRYPTO_PASS="$(cat "${PCLOUD_CRYPTO_PASS_FILE}")"
fi
unset PCLOUD_AUTH_TOKEN PCLOUD_AUTH_TOKEN_FILE PCLOUD_CRYPTO_PASS PCLOUD_CRYPTO_PASS_FILE PCLOUD_CRYPT

mkdir -p "${MOUNTPOINT}"

if [ -n "${TOKEN}" ]; then
  echo "Saving auth token"
  pcloud-cli auth login --token "${TOKEN}"
  unset TOKEN
elif ! pcloud-cli auth status >/dev/null 2>&1; then
  echo "No credentials found. Log in once, the login is kept in the volume for ~/.pcloud-cli:"
  echo "  docker exec -it <container> pcloud-cli auth login"
  echo "or set PCLOUD_AUTH_TOKEN / PCLOUD_AUTH_TOKEN_FILE."
fi

echo "Starting pCloud client at ${MOUNTPOINT}"
pcloud-cli start --foreground "${MOUNTPOINT}" &
DAEMON=$!

# Let the daemon finish its sync before the container goes away
trap 'echo "Stopping pCloud client"; pcloud-cli stop || kill "${DAEMON}" 2>/dev/null || true' TERM INT

if [ -n "${CRYPTO_PASS}" ]; then
  (
    for _ in $(seq 1 60); do
      if pcloud-cli status 2>/dev/null | grep -q "Authenticated: true"; then
        if PCLOUD_CRYPTO_PASS="${CRYPTO_PASS}" pcloud-cli crypto start; then
          exit 0
        fi
      fi
      sleep 2
    done
    echo "Could not unlock the Crypto folder" >&2
  ) &
fi

# wait is interrupted by the trap, so wait again until the daemon is really gone
while kill -0 "${DAEMON}" 2>/dev/null; do
  wait "${DAEMON}" || true
done
