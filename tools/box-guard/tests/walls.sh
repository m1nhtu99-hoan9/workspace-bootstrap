#!/usr/bin/env bash
# The six walls and the two agent screens. Run it in a terminal tab that you can watch.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
status=0
echo "== internet, router and Mac services, logins, clipboard, planted Git code, agent screens"
python3 -B "$here/walls.py" || status=1
echo "== the Mac's localhost, with a Colima control"
"$here/localhost.sh" || status=1
exit "$status"
