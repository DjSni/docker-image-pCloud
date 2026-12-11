# docker-image-pCloud

Docker image for the official pCloud console client (`pcloud-cli`, https://github.com/pCloud/console-client). Made for an easy integration into UnRAID with environment variables.
The image installs the released binary, nothing is compiled anymore. Renovate keeps the client version up to date (previews as well as stable releases); every new version is built and pushed automatically.

Also on GitHub: https://github.com/DjSni/docker-image-pCloud

Platforms: `linux/amd64`, `linux/arm64`, `linux/arm/v7`.

## Environment Variables

| Variable | Default | Description |
| --- | --- | --- |
| PCLOUD_AUTH_TOKEN | | pCloud auth token (saved in the config volume on first start) |
| PCLOUD_AUTH_TOKEN_FILE | | Path to a file (e.g. Docker secret) containing the auth token |
| PCLOUD_MOUNTPOINT | /data | Mountpoint inside the container (`PCLOUD_MOUNT` still works) |
| PCLOUD_CRYPTO_PASS | | Crypto password, unlocks the Crypto folder after start (`PCLOUD_CRYPT` still works) |
| PCLOUD_CRYPTO_PASS_FILE | | Path to a file containing the crypto password |

The client keeps its login and sync database in `/root/.pcloud-cli`, mount a volume there.

## Login

The v3 client no longer logs in with user name and password (`PCLOUD_USER` and `PCLOUD_2FA` are gone). Either log in once inside the running container, the token is kept in the volume:

```
docker exec -it pcloud pcloud-cli auth login
```

or pass an auth token with `PCLOUD_AUTH_TOKEN`/`PCLOUD_AUTH_TOKEN_FILE`.

## Migrating from the old image

- The config directory changed from `/root/.pcloud` to `/root/.pcloud-cli`, a new login is needed.
- `PCLOUD_USER`, `PCLOUD_2FA`, `USER` and `GROUP` are not used anymore.
- Pin an older image tag (from before the switch to v3) if you need the old client.

### docker-compose
```docker-compose
version: '3'
services:
  pcloud:
    image: dersni/docker-image-pcloud:latest
    volumes:
      - /your/path:/root/.pcloud-cli/
      - /mnt/pcloudDrive:/pcloud:shared
    environment:
      - PCLOUD_MOUNTPOINT=/pcloud
      - PCLOUD_AUTH_TOKEN=YOURTOKEN
      - PCLOUD_CRYPTO_PASS=YOURCRYPTPASS
    security_opt:
      - apparmor:unconfined
    devices:
      - /dev/fuse
    cap_add:
      - SYS_ADMIN
```

### docker run
```docker
docker run -e PCLOUD_MOUNTPOINT=/pcloud -e PCLOUD_AUTH_TOKEN=YOURTOKEN -e PCLOUD_CRYPTO_PASS=YOURCRYPTPASS -v /your/path:/root/.pcloud-cli/:rw -v /mnt/pcloudDrive:/pcloud:shared --cap-add SYS_ADMIN --device /dev/fuse --security-opt apparmor:unconfined dersni/docker-image-pcloud:latest
```
