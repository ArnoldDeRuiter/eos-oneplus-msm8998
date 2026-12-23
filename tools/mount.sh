#!/bin/bash
# Mounts (creating on first use) the compressed source volume on the SSD, and adds zram swap.
set -e
TOP=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd); [ -f "$TOP/config.env" ] && . "$TOP/config.env"
[ -n "$SSD" ] || { SSD=$TOP/storage; SSD_IS_DIR=1; }; IMG=$SSD/src.btrfs
# SSD_IS_DIR=1 allows a plain directory on an internal disk instead of a separate drive
[ "${SSD_IS_DIR:-0}" = 1 ] && [ -d "$SSD" ] || mountpoint -q "$SSD" || { echo "SSD is not mounted at $SSD"; exit 1; }
if [ ! -e "$IMG" ]; then truncate -s 500G "$IMG"; sudo mkfs.btrfs -q -m single -L eos17 "$IMG"; fi
mkdir -p "$TOP"/{src,state,logs}
mountpoint -q "$TOP/src" || sudo mount -o loop,noatime,compress-force=zstd:3,discard=async "$IMG" "$TOP/src"
sudo chown "$(id -un):" "$TOP/src"; mkdir -p "$TOP"/src/{out,.tmp}
if ! grep -q zram /proc/swaps; then
  sudo modprobe zram; Z=$(sudo zramctl --find --size 24G --algorithm zstd); sudo mkswap -q "$Z"; sudo swapon -p 100 "$Z"
fi
