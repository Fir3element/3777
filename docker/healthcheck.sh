#!/bin/bash
# Docker health check: ask the status protocol on 7171 for "info".
# The server answers one request per IP every statusTimeout and closes the
# others right away, which also means it is up. While it is still loading,
# nothing reads the socket and the read below times out.
exec 3<>/dev/tcp/127.0.0.1/7171 || exit 1
printf '\006\000\377\377info' >&3
timeout 5 cat <&3 > /dev/null || exit 1
