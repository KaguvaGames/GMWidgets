#!/bin/bash
# The whole simulator test in one go: autotest, then the home screen tests, then the simulator off again, also after an error.
#     bash tools/mac/wg_ios_test.sh [work folder] [home screen tests...]
# The test Mac has 8 GB: ~/tools/simlock.sh, when it exists, waits until the Android emulator is off duty and keeps its lock until the end.
HERE="$(cd "$(dirname "$0")" && pwd)"; WORK="${1:-/tmp/gmx_gmwidgets_ios}"; shift
if [ -z "${WG_LOCKED:-}" ] && [ -x ~/tools/simlock.sh ]; then export WG_LOCKED=1; exec ~/tools/simlock.sh bash "$HERE/wg_ios_test.sh" "$WORK" "$@"; fi
trap 'bash "$HERE/wg_ios_sim.sh" "$WORK" off' EXIT
bash "$HERE/wg_ios_sim.sh" "$WORK" && bash "$HERE/wg_ios_ui.sh" "$WORK" "$@"
