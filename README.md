# Peercoin container

[![Image build](https://github.com/arqop/docker-peercoin/actions/workflows/publish.yml/badge.svg)](https://github.com/arqop/docker-peercoin/actions/workflows/publish.yml)

Builds Peercoin Core v0.15.1ppc from the pinned upstream `arqop/Peercoin` commit and publishes `ghcr.io/arqop/peercoin`. The Linux amd64 image runs as UID/GID 10001 with a real `/home/peercoin` home directory. It contains `peercoind`, `peercoin-cli`, `peercoin-tx`, and `peercoin-wallet`; the daemon is the direct container process.

The source archive SHA-256 and Debian Trixie base image digest are pinned. The build uses the same upstream commit and build configuration as the existing Elias deployment.

## Configure and run

```sh
install -d -m 0700 peercoin-data
cp peercoin.conf.example peercoin-data/peercoin.conf
# Set rpcpassword to a unique, long secret.
chmod 0600 peercoin-data/peercoin.conf
sudo chown -R 10001:10001 peercoin-data
docker compose up -d
```

Compose publishes only Peercoin's default mainnet P2P port, TCP 9901. RPC port 9902 is not published and binds inside the container for the healthcheck. Keep the complete `peercoin-data` directory when replacing the container. Back it up before changing daemon versions or moving data. The image does not create or load a wallet automatically.

## License

Container materials are MIT licensed. Peercoin's upstream `COPYING` is included in the image at `/usr/share/doc/peercoin/COPYING`.
