#!/usr/bin/env bash
# smoke_test.sh — sequential curl smoke test with X-Real-IP header
# Usage: ./tools/loadtest/smoke_test.sh [COUNT] [URL] [IP]
# Example: ./tools/loadtest/smoke_test.sh 50 "http://127.0.0.1:8888/?q=test&format=json" 1.2.3.4

set -euo pipefail
COUNT=${1:-30}
URL=${2:-"http://127.0.0.1:8888/?q=test&format=json"}
IP=${3:-"1.2.3.4"}

TMP_TIMES=$(mktemp)
TMP_CODES=$(mktemp)

echo "Running ${COUNT} sequential requests to ${URL} with X-Real-IP=${IP}"
for i in $(seq 1 ${COUNT}); do
  out=$(curl -s -w "%{http_code} %{time_total}\n" -o /tmp/smoke_body.tmp -H "X-Real-IP: ${IP}" --max-time 10 "${URL}" ) || out="$? 0.000"
  code=$(echo "$out" | awk '{print $1}')
  time=$(echo "$out" | awk '{print $2}')
  # sanitize
  if [[ -z "$code" ]]; then code=0; fi
  if [[ -z "$time" ]]; then time=0; fi
  echo "$code" >> "$TMP_CODES"
  echo "$time" >> "$TMP_TIMES"
  echo "$i: $code $time"
done

echo
echo "Summary (status codes):"
sort "$TMP_CODES" | uniq -c | awk '{print $2": "$1}'

echo
echo "Latency summary (seconds):"
python3 - <<PY
import sys
times=[]
with open('$TMP_TIMES') as f:
  for line in f:
    try:
      times.append(float(line.strip()))
    except:
      pass
if not times:
  print('no samples')
  sys.exit(0)
times.sort()
count=len(times)
avg=sum(times)/count
def pct(p):
  idx=int(p*count)
  if idx>=count: idx=count-1
  return times[idx]
print(f'samples={count} avg={avg:.4f} p50={pct(0.50):.4f} p90={pct(0.90):.4f} p95={pct(0.95):.4f} p99={pct(0.99):.4f}')
PY

rm -f "$TMP_TIMES" "$TMP_CODES" /tmp/smoke_body.tmp
