#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=latest}"
SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 18 Pro Max}"
PROJECT="tv-box-native.xcodeproj"
SCHEME="tv-box-native"
BUILD_DIR="${BUILD_DIR:-$HOME/Library/Caches/tv-box-native}"
# The minimum line coverage of the package, the app under UI tests, and the Edge Functions; the environment can override each.
while IFS='=' read -r name value; do
    [ -n "${!name:-}" ] || printf -v "$name" '%s' "$value"
done < scripts/coverage-minimums.env

setup() {
    for tool in swiftlint xcodegen periphery xcbeautify; do
        command -v "$tool" >/dev/null || brew install "$tool"
    done
    # Without Developer Mode for this account, macOS stops the first UI test run behind a hidden password prompt.
    DevToolsSecurity -status | grep -q enabled || echo "UI tests need Developer Mode: run sudo DevToolsSecurity -enable" >&2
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

# Builds the app and its tests, writing the index the dead-code scan reads.
build() {
    xcodebuild build-for-testing -project "$PROJECT" -scheme "$SCHEME" -destination "$DESTINATION" \
        -derivedDataPath "$BUILD_DIR/derived" -enableCodeCoverage YES -quiet COMPILER_INDEX_STORE_ENABLE=YES
}

simulator() { xcrun simctl bootstatus "$SIMULATOR_NAME" -b; }

# Simulators to run UI tests on at once: one per two performance cores and per 4 GB of memory, at most 8 (UI_WORKERS overrides).
ui_workers() {
    if [[ -n "${UI_WORKERS:-}" ]]; then
        echo "$UI_WORKERS"
        return
    fi
    local cores memory workers
    cores="$(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null || sysctl -n hw.physicalcpu)"
    memory="$(($(sysctl -n hw.memsize) / 1073741824 / 4))"
    workers="$((cores / 2))"
    ((workers > memory)) && workers="$memory"
    ((workers > 8)) && workers=8
    ((workers < 1)) && workers=1
    echo "$workers"
}

# Drops xcodebuild's own debugger chatter, which says nothing about the tests.
quiet() { grep --line-buffered -v -e 'IDELaunchParametersSnapshot' -e 'IDETestOperationsObserverDebug' || true; }

# Prints one line per test as it finishes (through xcbeautify when it's installed), so a long run shows its progress.
pretty() {
    if command -v xcbeautify >/dev/null; then
        xcbeautify --disable-colored-output
    else
        cat
    fi
}

# Runs the UI tests in parallel; .verify/only-testing narrows the run and UI_SHARD=2/5 runs the second of five class shares.
ui() {
    local bundle="$BUILD_DIR/ui.xcresult" status=0 only=() workers parallel=NO
    workers="$(ui_workers)"
    rm -rf "$bundle"
    if [[ -s .verify/only-testing ]]; then
        while IFS= read -r test; do [[ -n "$test" ]] && only+=("-only-testing:$test"); done < .verify/only-testing
    elif [[ -n "${UI_SHARD:-}" ]]; then
        while IFS= read -r test; do only+=("$test"); done < <(python3 scripts/ui-shard.py "$UI_SHARD")
    fi
    if ((workers > 1)); then
        parallel=YES
        # Xcode boots a clone of this simulator for each worker; the clones copy it, so it stays shut down.
        xcrun simctl shutdown "$SIMULATOR_NAME" 2>/dev/null || true
    else
        simulator
    fi
    echo "Running UI tests on $workers simulator(s): $(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null || sysctl -n hw.physicalcpu) performance cores, $(($(sysctl -n hw.memsize) / 1073741824)) GB memory"
    xcodebuild test-without-building -project "$PROJECT" -scheme "$SCHEME" -destination "$DESTINATION" \
        -derivedDataPath "$BUILD_DIR/derived" -resultBundlePath "$bundle" -enableCodeCoverage YES \
        -parallel-testing-enabled "$parallel" -parallel-testing-worker-count "$workers" \
        -test-timeouts-enabled YES -default-test-execution-time-allowance 300 \
        ${only[@]+"${only[@]}"} 2>&1 | quiet | pretty || status=$?
    [ "$status" -eq 0 ] || failures
    return "$status"
}

# Lists the last UI run's slowest tests and classes, and the steps inside the slowest tests, to keep the suite fast.
timings() {
    local bundle="$BUILD_DIR/ui.xcresult" tests="$BUILD_DIR/ui-tests.json"
    xcrun xcresulttool get test-results tests --path "$bundle" --compact > "$tests"
    python3 scripts/print-test-timings.py summary "$tests"
    for id in $(python3 scripts/print-test-timings.py slowest "$tests"); do
        xcrun xcresulttool get test-results activities --path "$bundle" --test-id "$id" --compact |
            python3 scripts/print-test-timings.py steps "$id"
    done
}

# Checks how much of the app's own code the last full UI run reached.
uicoverage() {
    xcrun xccov view --report --json "$BUILD_DIR/ui.xcresult" | python3 scripts/check-ui-coverage.py "$UI_COVERAGE_MIN"
}

# Exports the screenshots and other attachments of the last UI test run into .verify/attachments.
attachments() {
    rm -rf .verify/attachments
    xcrun xcresulttool export attachments --path "$BUILD_DIR/ui.xcresult" --output-path .verify/attachments
}

# Prints every failure recorded in the last UI test run, then the steps each failed test took.
failures() {
    local bundle="$BUILD_DIR/ui.xcresult" tests="$BUILD_DIR/ui-tests.json"
    xcrun xcresulttool get test-results tests --path "$bundle" --compact > "$tests"
    python3 scripts/print-test-failures.py messages < "$tests"
    for id in $(python3 scripts/print-test-failures.py ids < "$tests"); do
        xcrun xcresulttool get test-results activities --path "$bundle" --test-id "$id" --compact |
            python3 scripts/print-test-timings.py steps "$id"
    done
}

# Waits up to a minute for the local Edge Runtime to answer a GET with its 405, checking twice a second.
functions_ready() {
    local _
    for _ in $(seq 120); do
        [[ "$(curl -s -o /dev/null -w '%{http_code}' -H "apikey: $ANON_KEY" -H "Authorization: Bearer $ANON_KEY" \
            "$API_URL/functions/v1/delete-account")" == 405 ]] && return 0
        sleep 0.5
    done
    return 1
}

backend() {
    # Homebrew keeps libpq's psql off the PATH, so use it from its own folder when it's installed that way.
    command -v brew >/dev/null && [ -x "$(brew --prefix libpq 2>/dev/null)/bin/psql" ] && PATH="$(brew --prefix libpq)/bin:$PATH"
    for tool in docker supabase deno psql; do
        command -v "$tool" >/dev/null || { echo "Missing $tool; see the Backend tests section of the README." >&2; return 1; }
    done
    supabase start -x studio,imgproxy,mailpit,logflare,vector
    supabase migration up --local
    eval "$(supabase status -o env)"
    mkdir -p "$BUILD_DIR"
    # The Edge Runtime boots while the SQL tests run, then the run waits only until it answers.
    supabase functions serve >"$BUILD_DIR/functions.log" 2>&1 &
    trap 'kill $! 2>/dev/null' EXIT
    for sql in supabase/tests/*.sql; do
        psql "$DB_URL" -v ON_ERROR_STOP=1 -q -f "$sql"
    done
    functions_ready || { cat "$BUILD_DIR/functions.log" >&2; return 1; }
    rm -rf "$BUILD_DIR/deno-coverage"
    SUPABASE_URL="$API_URL" SUPABASE_ANON_KEY="$ANON_KEY" SUPABASE_SERVICE_ROLE_KEY="$SERVICE_ROLE_KEY" \
        deno test --allow-net --allow-env --allow-read=supabase/functions --coverage="$BUILD_DIR/deno-coverage" supabase/functions/tests/
    deno coverage --lcov "$BUILD_DIR/deno-coverage" | python3 scripts/check-backend-coverage.py "$BACKEND_COVERAGE_MIN"
}

# Scans for unused code with the index the build writes, so the app is built once rather than twice.
deadcode() {
    build
    periphery scan --skip-build --index-store-path "$BUILD_DIR/derived/Index.noindex/DataStore" --strict --quiet
}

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
    setup | generate | lint | package | coverage | build | simulator | ui | uicoverage | failures | timings | attachments | icon | backend | deadcode) run "$1" ;;
    all)
        run lint
        run coverage
        run build
        run ui
        run uicoverage
        run deadcode
        ;;
    *)
        echo "usage: $0 [setup|generate|lint|package|coverage|build|simulator|ui|uicoverage|failures|timings|attachments|icon|backend|deadcode|all]" >&2
        exit 2
        ;;
esac
