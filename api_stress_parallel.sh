#!/usr/bin/env bash

URL="$1"
WORKERS="${2:-5}"
INTERVAL="${3:-0}"
TIMEOUT=5

ERROR_LOG="api_errors.log"
SUCCESS_LOG="api_success.log"

STATS_FILE="/tmp/api_stats.$$"
LOCK_DIR="/tmp/api_stress_lock.$$"

# stats: total success conn_error total_time
echo "0 0 0 0" > "$STATS_FILE"

lock() {
    while ! mkdir "$LOCK_DIR" 2>/dev/null; do
        sleep 0.001
    done
}

unlock() {
    rmdir "$LOCK_DIR"
}

update_stats() {
    lock
    read total success conn_error total_time < "$STATS_FILE"

    total=$((total + 1))

    if [ "$1" = "success" ]; then
        success=$((success + 1))
        total_time=$(awk "BEGIN {print $total_time + $2}")
    else
        conn_error=$((conn_error + 1))
    fi

    echo "$total $success $conn_error $total_time" > "$STATS_FILE"
    unlock
}

log_error() {
    lock
    echo "$1 | error=$2 | http=$3 | time=${4}s" >> "$ERROR_LOG"
    unlock
}

log_success() {
    lock
    echo "$1 | http=$2 | time=${3}s" >> "$SUCCESS_LOG"
    unlock
}

worker() {
    while true; do
        ts=$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")
        start_ts=$(date +%s.%N)
        curl_err=$(mktemp)

        result=$(curl -s -o /dev/null \
            -w "%{http_code} %{time_total}" \
            --connect-timeout "$TIMEOUT" \
            --max-time "$TIMEOUT" \
            "$URL" 2>"$curl_err")

        code=$?
        end_ts=$(date +%s.%N)
        elapsed=$(awk "BEGIN {printf \"%.3f\", $end_ts - $start_ts}")
        err_msg=$(tr '\n' ' ' < "$curl_err")
        rm -f "$curl_err"

        if [ "$code" -ne 0 ]; then
            update_stats error
            log_error "$ts" "connection_error(curl_exit=$code): $err_msg" "-" "$elapsed"
        else
            http=$(awk '{print $1}' <<< "$result")
            time=$(awk '{print $2}' <<< "$result")

            if [[ "$http" =~ ^[23] ]]; then
                update_stats success "$time"
                log_success "$ts" "$http" "$time"
            else
                update_stats error
                log_error "$ts" "http_error" "$http" "$time"
            fi
        fi

        sleep "$INTERVAL"
    done
}

cleanup() {
    echo
    echo "Stopping..."
    pkill -P $$
    rm -f "$STATS_FILE"
    rmdir "$LOCK_DIR" 2>/dev/null
    exit 0
}

trap cleanup SIGINT SIGTERM

echo "---- START $(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ") ----" >> "$ERROR_LOG"
echo "---- START $(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ") ----" >> "$SUCCESS_LOG"

for ((i=1;i<=WORKERS;i++)); do
    worker &
done

while true; do
    read total success conn_error total_time < "$STATS_FILE"

    avg=0
    if [ "$success" -gt 0 ]; then
        avg=$(awk "BEGIN {printf \"%.3f\", $total_time / $success}")
    fi

    pct=0
    if [ "$total" -gt 0 ]; then
        pct=$(awk "BEGIN {printf \"%.2f\", ($conn_error * 100) / $total}")
    fi

    clear
    echo "Endpoint: $URL"
    echo "Workers:  $WORKERS"
    echo "-----------------------------"
    echo "Total requests:        $total"
    echo "Successful responses:  $success"
    echo "Connection errors:     $conn_error"
    echo "Conn. error percent:   $pct %"
    echo "Average response time: $avg s"
    echo
    echo "Success log: $SUCCESS_LOG"
    echo "Error log:   $ERROR_LOG"

    sleep 1
done
