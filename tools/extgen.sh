#!/bin/bash
# Regenerates the extgen glue on the Mac mini (extgen runs there: ~/tools/extgen/extgen) and copies the generated
# files back. Run from Git Bash on the laptop:   bash tools/extgen.sh
# Sends spec.gmidl, config.json and the extension .yy; brings back only generated files (never src/ or the
# hand-written Java classes), then runs tools/gen_project.py, which keeps the .yy settings and the new function list.
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REMOTE='~/Github/GMWidgets'
EXTREL=source/GMWidgets_gml/extensions/GMWidgets
cd "$ROOT"
tar cf - "$EXTREL/source/spec.gmidl" "$EXTREL/source/config.json" "$EXTREL/GMWidgets.yy" |
    ssh -o BatchMode=yes macmini "mkdir -p $REMOTE && cd $REMOTE && tar xf - && cd $EXTREL/source && ~/tools/extgen/extgen --config config.json | tail -3"
ssh -o BatchMode=yes macmini "cd $REMOTE && tar cf - $EXTREL/source/code_gen $EXTREL/source/CMakeLists.txt $EXTREL/source/CMakePresets.json \
    $EXTREL/source/cmake $EXTREL/source/extgen.schema.json $EXTREL/source/config.json $EXTREL/AndroidSource/Java/code_gen \
    $EXTREL/injections $EXTREL/GMWidgets.yy source/GMWidgets_gml/scripts/GMWidgets_API/GMWidgets_API.gml \
    source/GMWidgets_gml/scripts/ExtensionCore_api/ExtensionCore_api.gml docs/extgen_docs.js" | tar xf -
python "$ROOT/tools/gen_project.py"
