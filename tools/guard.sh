#!/bin/bash
# Stops only this project's jobs when disk space runs low (default: NVMe < 80G or SSD < 15G free).
TOP=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
[ -f "$TOP/config.env" ] && . "$TOP/config.env"
while sleep 10; do
  h=$(df --output=avail -BG $TOP | tail -1 | tr -dc 0-9); s=$(df --output=avail -BG "${SSD:-$TOP/storage}" | tail -1 | tr -dc 0-9)
  if [ "$h" -lt "${MIN_HOST_GB:-80}" ] || [ "$s" -lt "${MIN_SSD_GB:-15}" ]; then
    echo "$(date +%T) LOW DISK nvme=${h}G ssd=${s}G: stopping jobs"
    pkill -TERM -f '^python3 tools/fetch.py'
    [ -f $TOP/state/.build.pgid ] && kill -TERM -- -$(cat $TOP/state/.build.pgid)
    exit 1
  fi
done
