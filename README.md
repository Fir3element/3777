# The Forgotten Server 0.4 (rev 3777)

OpenTibia server for Tibia 8.60, based on The Forgotten Server 0.4 rev 3777, with bugfixes and a few additions such as the cast system.

## Download

Windows builds are on the [Releases](https://github.com/Fir3element/3777/releases) page, for 64 and 32 bits. Each zip has the server, `data/`, `mods/`, the SQL schemas and a `config.lua`. Nothing else needs to be installed.

The default `config.lua` uses MySQL/MariaDB: create a database, import `schemas/mysql.sql` and fill in the `sql*` settings. To use SQLite instead, set `sqlType = "sqlite"` and create the database file next to the server:

```
sqlite3 theforgottenserver.s3db < schemas/sqlite.sql
```

Log in with account `1`, password `1` to create an account and characters with the Account Manager.

## Docker

```
docker build -f docker/Dockerfile -t tfs04 .
docker run -d --name tfs --stop-timeout 120 -p 7171:7171 -p 7172:7172 tfs04
```

The image uses SQLite by default and keeps the database in the `/var/lib/tfs` volume. For MariaDB there is a Compose file that also creates the database:

```
docker compose -f docker/docker-compose.yml up --build
```

Settings come from environment variables: `TFS_IP` (the address sent to clients in the character list), `TFS_SERVER_NAME`, `TFS_SQL_TYPE`, `TFS_SQL_HOST`, `TFS_SQL_PORT`, `TFS_SQL_USER`, `TFS_SQL_PASS` and `TFS_SQL_DATABASE`.

Stop the server with `docker stop -t 120 tfs`: it saves before exiting, and Docker's default timeout is too short for that.

## Building

### Linux

On Ubuntu 26.04, which is what the Docker image uses:

```
sudo apt install build-essential cmake ninja-build libboost-dev libboost-filesystem-dev libboost-thread-dev \
    libxml2-dev libgmp-dev libluajit-5.1-dev libssl-dev zlib1g-dev libsqlite3-dev libmariadb-dev-compat
cmake --preset linux
cmake --build --preset linux
```

The server is built at `build/linux/theforgottenserver`. Run it from the repository root, where `config.lua` and `data/` are; the first configure creates `config.lua` from `config.lua.dist`.

### Windows

You need Visual Studio 2026 with the C++ workload and a clone of [vcpkg](https://github.com/microsoft/vcpkg) with the `VCPKG_ROOT` environment variable pointing to it. vcpkg builds the dependencies on the first configure, which takes a while.

```
cmake --preset windows
cmake --build --preset windows
```

The server is built at `build\windows\RelWithDebInfo\theforgottenserver.exe`. Use the `windows-x86` preset for a 32-bit build. Visual Studio can also open the folder directly and pick up the presets.

## Credits

The Forgotten Server was written by the OpenTibia and OTLand communities. Thanks to gesior, slawkens and Tofame for the bug reports and fixes sent here.

## License

GPL-3.0, see [LICENSE](LICENSE).
