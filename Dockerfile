# syntax=docker/dockerfile:1
FROM debian:trixie-slim@sha256:5fb70129351edec3723d13f427400ecae3f13b83750e23ad47c46721effcf2db AS build
ARG PEERCOIN_COMMIT=1af7509666a7ce68b2c6102c772ac803d214fda1
ARG PEERCOIN_ARCHIVE_SHA256=b006ac78d62e1217767c707139132e1e687e14d7e21d1379a945cb9e9fca3b6d
ARG MAKE_JOBS=1
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl pkg-config libtool autotools-dev automake binutils \
    build-essential bsdmainutils python3 libevent-dev libboost-dev libssl-dev \
    libsqlite3-dev libzmq3-dev systemtap-sdt-dev libdb-dev libdb++-dev \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /tmp
RUN curl --fail --show-error --location --retry 3 \
      https://codeload.github.com/arqop/Peercoin/tar.gz/${PEERCOIN_COMMIT} -o peercoin.tar.gz \
 && echo "${PEERCOIN_ARCHIVE_SHA256}  peercoin.tar.gz" | sha256sum --check --strict \
 && mkdir peercoin-src && tar -xzf peercoin.tar.gz -C peercoin-src --strip-components=1 \
 && rm peercoin.tar.gz
WORKDIR /tmp/peercoin-src
RUN ./autogen.sh && mkdir build && cd build && ../configure \
      --without-gui --disable-tests --disable-bench --enable-wallet \
      --with-incompatible-bdb --without-miniupnpc --without-natpmp \
 && make -j"${MAKE_JOBS}" \
 && strip --strip-unneeded src/peercoind src/peercoin-cli src/peercoin-tx src/peercoin-wallet \
 && mkdir -p /out/bin \
 && install -m 0755 src/peercoind src/peercoin-cli src/peercoin-tx src/peercoin-wallet /out/bin/

FROM debian:trixie-slim@sha256:5fb70129351edec3723d13f427400ecae3f13b83750e23ad47c46721effcf2db
ARG PEERCOIN_VERSION=0.15.1ppc
ARG PEERCOIN_COMMIT=1af7509666a7ce68b2c6102c772ac803d214fda1
LABEL org.opencontainers.image.title="Peercoin Core" \
      org.opencontainers.image.description="Peercoin daemon built from pinned upstream source" \
      org.opencontainers.image.source="https://github.com/arqop/docker-peercoin" \
      org.opencontainers.image.documentation="https://github.com/arqop/docker-peercoin" \
      org.opencontainers.image.revision="${PEERCOIN_COMMIT}" \
      org.opencontainers.image.version="${PEERCOIN_VERSION}"
ENV DEBIAN_FRONTEND=noninteractive HOME=/home/peercoin
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates libevent-2.1-7t64 libevent-pthreads-2.1-7t64 libboost-filesystem1.83.0 libboost-system1.83.0 \
      libboost-thread1.83.0 libboost-chrono1.83.0 libboost-program-options1.83.0 \
      libssl3t64 libsqlite3-0 libzmq5 libdb5.3++t64 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system --gid 10001 peercoin \
    && useradd --system --uid 10001 --gid 10001 --create-home --home-dir /home/peercoin --shell /usr/sbin/nologin peercoin \
    && install -d -o 10001 -g 10001 /home/peercoin/.peercoin /usr/share/doc/peercoin
COPY --from=build /out/bin/ /usr/local/bin/
COPY --from=build /tmp/peercoin-src/COPYING /usr/share/doc/peercoin/COPYING
RUN ldd /usr/local/bin/peercoind /usr/local/bin/peercoin-cli > /tmp/ldd \
    && ! grep -F 'not found' /tmp/ldd \
    && /usr/local/bin/peercoind -version | grep -F 'v0.15.1ppc' \
    && rm /tmp/ldd
WORKDIR /home/peercoin
USER 10001:10001
VOLUME ["/home/peercoin/.peercoin"]
EXPOSE 9901/tcp
HEALTHCHECK --interval=30s --timeout=10s --start-period=2m --retries=6 CMD peercoin-cli -datadir=/home/peercoin/.peercoin -conf=/home/peercoin/.peercoin/peercoin.conf -rpcconnect=::1 -rpcport=9902 getblockcount >/dev/null || exit 1
ENTRYPOINT ["peercoind"]
CMD ["-datadir=/home/peercoin/.peercoin", "-conf=/home/peercoin/.peercoin/peercoin.conf", "-daemon=0", "-printtoconsole"]
