import http from 'k6/http';
import { check } from 'k6';

export const options = {
  scenarios: {
    constant_request_rate: {
      executor: 'constant-arrival-rate',
      rate: 1000, // iterations per second
      timeUnit: '1s',
      duration: '60s',
      preAllocatedVUs: 200,
      maxVUs: 1000,
    },
  },
  thresholds: {
    'http_req_duration': ['p(95)<500'],
  },
};

export default function () {
  const url = __ENV.TARGET || 'http://localhost:8888/?q=test&format=json';
  const ip = __ENV.X_REAL_IP || '1.2.3.4';
  const params = { headers: { 'X-Real-IP': ip } };
  const res = http.get(url, params);
  check(res, {
    'status is 200': (r) => r.status === 200,
  });
}
