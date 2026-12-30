#!/usr/bin/env bash
set -euo pipefail

free_disk_space=$(df -h --output=avail / | tail -1 | tr -d ' ')
processes=$(ps -e --no-headers | wc -l)
services=$(systemctl list-units --type=service --state=running --no-legend | wc -l)

echo "- **$1**: $free_disk_space free, $processes processes, $services services" | tee -a "$GITHUB_STEP_SUMMARY"
