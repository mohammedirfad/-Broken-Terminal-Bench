# evidence/solve_BUGGED.py
# Deliberately-broken oracle used ONLY to prove the verifier catches a wrong
# solution. Do NOT put this in solution/ for real grading runs.
#
# Bug: off-by-one on total_requests (adds 1 extra to whatever the real
# count is), so it will never match the true line count in access.log.
# Handshake
import json
import re
from collections import Counter

paths, ips, total = Counter(), set(), 0
with open("/app/access.log") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        total += 1
        ips.add(line.split()[0])
        m = re.search(r'"(?:GET|POST|PUT|DELETE|HEAD|PATCH) (\S+) ', line)
        if m:
            paths[m.group(1)] += 1

with open("/app/report.json", "w") as out:
    json.dump(
        {
            "total_requests": total + 1,  # <-- BUG: off by one
            "unique_ips": len(ips),
            "top_path": paths.most_common(1)[0][0],
        },
        out,
    )
print("wrote /app/report.json (BUGGED)")
