#!/bin/bash
# Coverage gate: runs the WattKit tests without the opt-in hardware suite and fails unless every line, function, region
# and branch in WattKit/Sources is covered. Nothing is committed until this passes.
set -euo pipefail
cd "$(dirname "$0")/../WattKit"

# Build output goes to .build/ at the repository root, next to the Xcode output, not to WattKit/.build.
scratch=../.build/WattKit

env -u WATTKIT_HARDWARE_TESTS swift test --scratch-path "$scratch" --enable-code-coverage

bin_path=$(swift build --scratch-path "$scratch" --show-bin-path)
profile="$bin_path/codecov/default.profdata"
binary="$bin_path/WattKitTests.xctest/Contents/MacOS/WattKitTests"
ignore='/(\.build|Tests)/'

xcrun llvm-cov report "$binary" -instr-profile "$profile" -ignore-filename-regex="$ignore"

summary=$(mktemp)
trap 'rm -f "$summary"' EXIT
xcrun llvm-cov export "$binary" -instr-profile "$profile" -ignore-filename-regex="$ignore" -summary-only > "$summary"

status=0
for metric in lines functions regions branches; do
    count=$(plutil -extract "data.0.totals.$metric.count" raw -o - "$summary")
    covered=$(plutil -extract "data.0.totals.$metric.covered" raw -o - "$summary")
    if [ "$covered" -ne "$count" ]; then
        echo "coverage gate: $metric $covered of $count covered"
        status=1
    fi
done

if [ "$status" -eq 0 ]; then
    echo "coverage gate: passed (100 % lines, functions, regions, branches)"
fi

exit "$status"
