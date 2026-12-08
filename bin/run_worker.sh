#!/bin/bash
#
# restart Celery worker every night at WORKER_RESTART_AT (default: 02:10, format HHMM)
# to release accumulated memory without restarting the container from the host.

set -u

RESTART_AT="${WORKER_RESTART_AT:-0210}"
celery_pid=""

start_celery() {
    python -m celery -A core.worker worker -B -l INFO &
    celery_pid=$!
    echo "[$(date '+%F %T')] celery worker started (pid $celery_pid)"
}

stop_celery() {
    if [ -n "$celery_pid" ] && kill -0 "$celery_pid" 2>/dev/null; then
        echo "[$(date '+%F %T')] stopping celery worker (pid $celery_pid, warm shutdown)"
        kill -TERM "$celery_pid"
        wait "$celery_pid" 2>/dev/null || true
        celery_pid=""
    fi
}

trap 'stop_celery; exit 0' TERM INT

start_celery
last_restart_date=""

while true; do
    sleep 60
    if [ "$RESTART_AT" = "off" ]; then
        continue
    fi
    today="$(date +%Y%m%d)"
    if [ "$(date +%H%M)" = "$RESTART_AT" ] && [ "$last_restart_date" != "$today" ]; then
        last_restart_date="$today"
        echo "[$(date '+%F %T')] scheduled worker restart at $RESTART_AT (memory release)"
        stop_celery
        start_celery
    fi
done
