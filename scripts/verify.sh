#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=latest}"
SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 17}"
PROJECT="tv-box-native.xcodeproj"
SCHEME="tv-box-native"
BUILD_DIR="${BUILD_DIR:-$HOME/Library/Caches/tv-box-native}"
COVERAGE_MIN="${COVERAGE_MIN:-$(cat scripts/coverage-threshold.txt)}"

setup() {
    for tool in swiftlint xcodegen periphery; do
        command -v "$tool" >/dev/null || brew install "$tool"
    done
}

generate() { xcodegen generate --spec project.yml; }

lint() { swiftlint lint --strict; }

package() { (cd Packages/TVBoxKit && swift test --enable-code-coverage --scratch-path "$BUILD_DIR/package"); }

coverage() {
    package
    local report
    report="$(cd Packages/TVBoxKit && swift test --show-codecov-path --scratch-path "$BUILD_DIR/package")"
    python3 scripts/check-coverage.py "$report" "$COVERAGE_MIN"
}

build() { xcodebuild build-for-testing -project "$PROJECT" -scheme "$SCHEME" -destination "$DESTINATION" -derivedDataPath "$BUILD_DIR/derived" -quiet; }

simulator() { xcrun simctl bootstatus "$SIMULATOR_NAME" -b; }

ui() {
    simulator
    xcodebuild test-without-building -project "$PROJECT" -scheme "$SCHEME" -destination "$DESTINATION" -derivedDataPath "$BUILD_DIR/derived" -quiet
}

deadcode() { periphery scan --project "$PROJECT" --schemes "$SCHEME" --strict --quiet; }

run() {
    printf '\n==> %s\n' "$1"
    "$1"
}

case "${1:-all}" in
    setup | generate | lint | package | coverage | build | simulator | ui | deadcode) run "$1" ;;
    all)
        run lint
        run coverage
        run build
        run ui
        run deadcode
        ;;
    *)
        echo "usage: $0 [setup|generate|lint|package|coverage|build|simulator|ui|deadcode|all]" >&2
        exit 2
        ;;
esac
