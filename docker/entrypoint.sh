#!/bin/sh
# Writes the runtime config.lua (config.lua.dist plus the TFS_* environment
# variables; the last assignment wins in Lua) and starts the server.
set -eu

TFS_HOME=/opt/tfs
STATE_DIR=/var/lib/tfs
CONFIG=/tmp/config.lua

sql_type=${TFS_SQL_TYPE:-sqlite}
sql_file=${TFS_SQL_FILE:-$STATE_DIR/theforgottenserver.s3db}

nl='
'
cr=$(printf '\r')

fail() {
	echo "tfs-entrypoint: $*" >&2
	exit 1
}

lua_str() {
	printf '"%s"' "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')"
}

# Only set what was given, and refuse values that would break the Lua file
set_str() {
	case "$2" in
		*"$nl"* | *"$cr"*) fail "the value for $1 contains a line break" ;;
	esac
	if [ -n "$2" ]; then echo "$1 = $(lua_str "$2")"; fi
}
set_num() {
	case "$2" in
		"") ;;
		*[!0-9]*) fail "the value for $1 must be a number, got '$2'" ;;
		*) echo "$1 = $2" ;;
	esac
}

if [ "$sql_type" = sqlite ] && [ ! -f "$sql_file" ]; then
	echo "First start: copying the empty SQLite database to $sql_file"
	cp "$TFS_HOME/dist/theforgottenserver.s3db" "$sql_file"
fi

{
	cat "$TFS_HOME/config.dist.lua"
	echo
	echo "-- Set by the Docker entrypoint"
	echo "bindOnlyGlobalAddress = true"
	set_str sqlType "$sql_type"
	set_str sqlFile "$sql_file"
	set_str ip "${TFS_IP:-}"
	set_str serverName "${TFS_SERVER_NAME:-}"
	set_str sqlHost "${TFS_SQL_HOST:-}"
	set_num sqlPort "${TFS_SQL_PORT:-}"
	set_str sqlUser "${TFS_SQL_USER:-}"
	set_str sqlPass "${TFS_SQL_PASS:-}"
	set_str sqlDatabase "${TFS_SQL_DATABASE:-}"
} > "$CONFIG"

cd "$TFS_HOME"
exec ./theforgottenserver --config="$CONFIG" "$@"
