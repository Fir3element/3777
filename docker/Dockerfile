# syntax=docker/dockerfile:1
# Build from the repository root:
#   docker build -f docker/Dockerfile -t tfs04 .

FROM ubuntu:26.04 AS build
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake ninja-build \
        libboost-dev libboost-filesystem-dev libboost-thread-dev \
        libxml2-dev libgmp-dev libluajit-5.1-dev libssl-dev zlib1g-dev \
        libsqlite3-dev libmariadb-dev-compat sqlite3 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /source
COPY CMakeLists.txt CMakePresets.json config.lua.dist ./
COPY src/ src/
RUN cmake --preset linux && cmake --build --preset linux \
    && strip build/linux/theforgottenserver
COPY schemas/sqlite.sql schemas/
RUN sqlite3 -bail theforgottenserver.s3db < schemas/sqlite.sql

FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        libboost-filesystem1.90.0 libboost-thread1.90.0 \
        libxml2-16 libgmp10 libluajit-5.1-2 libssl3t64 zlib1g libmariadb3 libsqlite3-0 \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --home-dir /opt/tfs --shell /usr/sbin/nologin tfs

WORKDIR /opt/tfs
COPY --from=build /source/build/linux/theforgottenserver ./
COPY --from=build /source/theforgottenserver.s3db dist/
COPY data/ data/
COPY mods/ mods/
COPY config.lua.dist config.dist.lua
COPY docker/entrypoint.sh /usr/local/bin/tfs-entrypoint
COPY docker/healthcheck.sh /usr/local/bin/tfs-healthcheck
RUN chmod 755 /usr/local/bin/tfs-entrypoint /usr/local/bin/tfs-healthcheck \
    && mkdir -p /var/lib/tfs data/logs \
    && chown -R tfs:tfs /var/lib/tfs data/logs

USER tfs
VOLUME ["/var/lib/tfs", "/opt/tfs/data/logs"]
EXPOSE 7171 7172
HEALTHCHECK --interval=30s --timeout=10s --start-period=5m --retries=3 CMD ["tfs-healthcheck"]
# SIGQUIT saves before shutting down, SIGTERM does not
STOPSIGNAL SIGQUIT
ENTRYPOINT ["tfs-entrypoint"]
