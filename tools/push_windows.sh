#!/bin/bash
# Copies the repo to the Windows test machine, runs the autotest in its desktop session and fetches the results to out/windows.
#     bash tools/push_windows.sh [ssh alias]
set -e
H="${1:-windowspc}"; cd "$(dirname "$0")/.."
mkdir -p out/windows
tar czf out/push_windows.tgz --exclude=out --exclude='*.zip' --exclude='*.xcframework' source/GMWidgets_gml tools/windows
ssh "$H" "powershell -NoProfile -Command \"Remove-Item -Recurse -Force C:\\gmx\\gmwidgets\\repo -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force C:\\gmx\\gmwidgets\\repo | Out-Null\""
scp -q out/push_windows.tgz "$H:C:/gmx/gmwidgets/repo.tgz"
ssh "$H" "cd /d C:\\gmx\\gmwidgets\\repo && tar xzf ..\\repo.tgz && powershell -NoProfile -ExecutionPolicy Bypass -File tools\\windows\\wg_task.ps1"
scp -q "$H:C:/gmx/gmwidgets/work/out/*" out/windows/
