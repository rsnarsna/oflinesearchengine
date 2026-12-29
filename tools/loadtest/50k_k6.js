import http from 'k6/http';
import { check } from 'k6';

/*
  50k k6 script.
  Notes:
  - A single machine rarely can produce 50k RPS. Run this script on multiple load-generator machines and divide the target rate.
  - Use environment variables to override RATE (default 50000) and DURATION (default 60s).
    Example: RATE=5000 DURATION=60s k6 run 50k_k6.js
*/

const TOTAL_RATE = Number(__ENV.RATE || 50000);
const DURATION = __ENV.DURATION || '60s';
const INSTANCE_ID = __ENV.INSTANCE_ID || 'instance';

export const options = {
  scenarios: {
    constant_request_rate: {
      executor: 'constant-arrival-rate',
      rate: TOTAL_RATE, // iterations per second (set lower per instance when distributed)
      timeUnit: '1s',
      duration: DURATION,
      preAllocatedVUs: 200,
      maxVUs: 2000,
    },
  },
  thresholds: {
    'http_req_duration': ['p(95)<800'],
  },
};

export default function () {
  const url = __ENV.TARGET || 'http://localhost:7777/?q=test&format=json';
  const ip = __ENV.X_REAL_IP || '1.2.3.4';
  const params = { headers: { 'X-Real-IP': ip } };
  const res = http.get(url, params);
  check(res, {
    'status is 200': (r) => r.status === 200,
  });
}
