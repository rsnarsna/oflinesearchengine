#!/usr/bin/env bash
# run_distributed_k6.sh — simple local runner to launch multiple k6 instances
# Usage: ./run_distributed_k6.sh <instances> <total_rate> <duration> <target_url>
# Example: ./run_distributed_k6.sh 4 20000 60s http://localhost:7777/?q=test&format=json

set -euo pipefail
if [ "$#" -lt 4 ]; then
  echo "Usage: $0 <instances> <total_rate> <duration> <target_url>"
  exit 2
fi

INSTANCES=$1
TOTAL_RATE=$2
DURATION=$3
TARGET=$4

RATE_PER=$((TOTAL_RATE / INSTANCES))

echo "Launching $INSTANCES k6 instances, $RATE_PER RPS each (total ~${TOTAL_RATE}) for ${DURATION} against ${TARGET}"

for i in $(seq 1 $INSTANCES); do
  OUTFILE="k6_instance_${i}.log"
  echo "Starting instance $i -> rate=$RATE_PER output=$OUTFILE"
  INSTANCE_ID="local-${i}" RATE=${RATE_PER} DURATION=${DURATION} TARGET="${TARGET}" \
    k6 run tools/loadtest/50k_k6.js > ${OUTFILE} 2>&1 &
  sleep 0.2
done

echo "All k6 instances started. Logs: k6_instance_*.log"
echo "Wait for them to finish or use 'tail -f k6_instance_*.log' to monitor progress."
