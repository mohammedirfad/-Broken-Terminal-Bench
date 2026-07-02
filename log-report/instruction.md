There is an Apache-style access log at `/app/access.log` in the working
directory. Parse it and write a JSON summary report to `/app/report.json`.

Your `/app/report.json` must satisfy all of the following, in order:

1. The file `/app/report.json` exists.
2. It contains valid JSON with exactly three keys: `total_requests`
   (integer), `unique_ips` (integer), and `top_path` (string). No other
   keys should be present.
3. `total_requests` is the total number of non-blank lines in
   `/app/access.log`.
4. `unique_ips` is the number of distinct client IP addresses (the first
   whitespace-separated field of each log line) that appear in the log.
5. `top_path` is the request path (e.g. `/index.html`) that appears most
   often across all requests in the log. Extract the path from the quoted
   request line, e.g. `"GET /index.html HTTP/1.1"` -> `/index.html`.

Example output shape (values are illustrative only, not the real answer):

```json
{"total_requests": 42, "unique_ips": 7, "top_path": "/home"}
```
