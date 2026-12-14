#!/bin/bash
# Copies the repo to the Mac and runs a script there:
#     bash tools/push_mac.sh tools/mac/wg_run_mac.sh [arguments]
set -e
H="${MAC_HOST:-macmini}"; cd "$(dirname "$0")/.."
ssh "$H" 'mkdir -p ~/Github/GMWidgets && cd ~/Github/GMWidgets && rm -rf source tools'
tar czf - --exclude=out --exclude=.git . | ssh "$H" 'cd ~/Github/GMWidgets && tar xzf - 2>/dev/null'
[ $# -gt 0 ] && ssh "$H" "cd ~/Github/GMWidgets && bash $*"
