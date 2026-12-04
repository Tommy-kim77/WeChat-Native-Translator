#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
test_source=${1:-Tests/macOS/Regression.swift}
mkdir -p .build/regression
# Keep the product views and model unchanged; suppress only application startup in this fixture host.
python3 - <<'PY'
from pathlib import Path
import os
s = Path('Sources/App.swift').read_text()
s = s.replace('@main\nstruct NativeTranslatorApp', 'struct NativeTranslatorApp')
s = s.replace('.task { await model.start(); await model.poll() }', '')
# The fixture supplies messages directly instead of starting the production polling task.
if os.environ.get('WECHAT_LIVE_MESSAGE_WATCH') != '1':
    s = s.replace('await model.watchMessages(in: room)', '_ = room')
target = Path('.build/regression/App.swift')
if not target.exists() or target.read_text() != s:
    target.write_text(s)
PY
sources=()
for file in Sources/*.swift; do
    [[ "$file" == Sources/App.swift ]] || sources+=("$file")
done
# Generated files on SMB can receive a late server timestamp during compilation.
# Compile identical local snapshots instead of racing that timestamp update.
fixture_dir=$(mktemp -d /private/tmp/wechat-regression.XXXXXX)
trap 'rm -rf -- "$fixture_dir"' EXIT
cp .build/regression/App.swift "$fixture_dir/App.swift"
cp "$test_source" "$fixture_dir/Test.swift"
xcrun swiftc -module-cache-path /private/tmp/wechat-regression-swift-cache -parse-as-library \
    "${sources[@]}" "$fixture_dir/App.swift" "$fixture_dir/Test.swift" \
    -framework AppKit -framework SwiftUI -framework Translation -framework NaturalLanguage -framework Security \
    -o .build/regression/macOS-tests
.build/regression/macOS-tests
