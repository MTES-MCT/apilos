#!/bin/sh
set -eu

rm -f /tmp/rustfs-ready
/etc/rustfs/entrypoint.sh "$@" &
server_pid=$!

cleanup() {
    if kill -0 "$server_pid" 2>/dev/null; then
        kill -TERM "$server_pid"
    fi
    wait "$server_pid" || true
}
trap cleanup EXIT
trap 'exit 143' TERM
trap 'exit 130' INT

attempt=0
until curl --fail --silent --max-time 2 http://localhost:9000/health >/dev/null; do
    if ! kill -0 "$server_pid" 2>/dev/null; then
        echo "RustFS exited before initialization" >&2
        exit 1
    fi
    attempt=$((attempt + 1))
    if [ "$attempt" -ge 60 ]; then
        echo "Timed out waiting for RustFS" >&2
        exit 1
    fi
    sleep 1
done

rc alias set local http://localhost:9000 "$RUSTFS_ACCESS_KEY" "$RUSTFS_SECRET_KEY"
if [ -n "${AWS_STORAGE_BUCKET_NAME:-}" ]; then
    rc bucket create --ignore-existing "local/$AWS_STORAGE_BUCKET_NAME"
fi
if [ -n "${AWS_ECOLOWEB_BUCKET_NAME:-}" ]; then
    rc bucket create --ignore-existing "local/$AWS_ECOLOWEB_BUCKET_NAME"
fi
touch /tmp/rustfs-ready

wait "$server_pid"
