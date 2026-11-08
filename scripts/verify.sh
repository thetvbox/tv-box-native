#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=latest}"
SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 18 Pro Max}"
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

# Runs the UI tests; a .verify/only-testing file (one target/class/test per line) narrows the run to those.
ui() {
    simulator
    local bundle="$BUILD_DIR/ui.xcresult" status=0 only=()
    rm -rf "$bundle"
    if [[ -s .verify/only-testing ]]; then
        while IFS= read -r test; do [[ -n "$test" ]] && only+=("-only-testing:$test"); done < .verify/only-testing
    fi
    xcodebuild test-without-building -project "$PROJECT" -scheme "$SCHEME" -destination "$DESTINATION" \
        -derivedDataPath "$BUILD_DIR/derived" -resultBundlePath "$bundle" -quiet ${only[@]+"${only[@]}"} || status=$?
    [ "$status" -eq 0 ] || failures
    return "$status"
}

# Exports the screenshots and other attachments of the last UI test run into .verify/attachments.
attachments() {
    rm -rf .verify/attachments
    xcrun xcresulttool export attachments --path "$BUILD_DIR/ui.xcresult" --output-path .verify/attachments
}

# Prints every failure message recorded in the last UI test run.
failures() {
    xcrun xcresulttool get test-results tests --path "$BUILD_DIR/ui.xcresult" --compact | python3 scripts/print-test-failures.py
}

backend() {
    for tool in docker supabase deno psql; do
        command -v "$tool" >/dev/null || { echo "Missing $tool; see the Backend tests section of the README." >&2; return 1; }
    done
    supabase start -x studio,imgproxy,mailpit,logflare,vector
    supabase migration up --local
    eval "$(supabase status -o env)"
    for sql in supabase/tests/*.sql; do
        psql "$DB_URL" -v ON_ERROR_STOP=1 -f "$sql"
    done
    mkdir -p "$BUILD_DIR"
    supabase functions serve >"$BUILD_DIR/functions.log" 2>&1 &
    trap 'kill $! 2>/dev/null' EXIT
    sleep 20
    SUPABASE_URL="$API_URL" SUPABASE_ANON_KEY="$ANON_KEY" SUPABASE_SERVICE_ROLE_KEY="$SERVICE_ROLE_KEY" \
        deno test --allow-net --allow-env supabase/functions/tests/
}

deadcode() { periphery scan --project "$PROJECT" --schemes "$SCHEME" --strict --quiet; }

# Copies the app icon images actool rendered for the last build into .verify/icon, to check the Liquid Glass icon.
icon() {
    mkdir -p .verify/icon
    find "$BUILD_DIR/derived/Build/Products" -path '*tv-box-native.app/AppIcon*.png' -exec cp {} .verify/icon/ \;
    ls .verify/icon
}

run() {
    printf '\n==> %s\n' "$1"
    "$1"
}

case "${1:-all}" in
    setup | generate | lint | package | coverage | build | simulator | ui | failures | attachments | icon | backend | deadcode) run "$1" ;;
    all)
        run lint
        run coverage
        run build
        run ui
        run deadcode
        ;;
    *)
        echo "usage: $0 [setup|generate|lint|package|coverage|build|simulator|ui|failures|attachments|icon|backend|deadcode|all]" >&2
        exit 2
        ;;
esac
