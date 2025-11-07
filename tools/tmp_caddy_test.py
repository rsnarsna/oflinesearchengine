#!/usr/bin/env python3
import http.client
import time
from collections import Counter

host='127.0.0.1'
port=80
print('=== single HEAD via Caddy (Host: yourdomain.com) ===')
try:
    conn = http.client.HTTPConnection(host, port, timeout=5)
    conn.putrequest('HEAD','/')
    conn.putheader('Host','yourdomain.com')
    conn.endheaders()
    r = conn.getresponse()
    print('HEAD', r.status, r.reason)
    conn.close()
except Exception as e:
    print('HEAD error', e)

print('\n=== 30 GET requests via Caddy with Host header ===')
results=[]
for i in range(30):
    try:
        conn = http.client.HTTPConnection(host, port, timeout=10)
        start=time.time()
        conn.request('GET', '/?q=test&format=json', headers={'Host':'yourdomain.com'})
        r = conn.getresponse()
        elapsed=time.time()-start
        print(f"{i+1}: {r.status} {elapsed:.4f}")
        results.append((r.status, elapsed))
        conn.close()
    except Exception as e:
        elapsed=time.time()-start
        print(f"{i+1}: error {e} {elapsed:.4f}")
        results.append(('err', elapsed))

codes=[str(s) for s,t in results]
print('\nSummary:')
print(Counter(codes))

times=[t for s,t in results if isinstance(t, float)]
if times:
    times.sort()
    count=len(times)
    avg=sum(times)/count
    def pct(p):
        idx=int(p*count)
        if idx>=count: idx=count-1
        return times[idx]
    print(f'samples={count} avg={avg:.4f} p50={pct(0.5):.4f} p90={pct(0.9):.4f} p95={pct(0.95):.4f} p99={pct(0.99):.4f}')
else:
    print('no timing samples')
