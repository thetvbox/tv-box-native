#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=latest}"
SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 18 Pro Max}"
# The oldest iOS the app supports, newest first as Apple offers them, and the simulator its UI tests and screenshots also run on.
IOS18_RUNTIME_VERSIONS="${IOS18_RUNTIME_VERSIONS:-18.7 18.6 18.5 18.4 18.3 18.2 18.1 18.0}"
IOS18_SIMULATOR="${IOS18_SIMULATOR:-iPhone 16 Pro Max iOS 18}"
# Where each simulator keeps its share's coverage profile: share-1, share-2 for iOS 27 and share18-1 for iOS 18.
UI_SHARES="${UI_SHARES:-share}"
# Frameworks the app uses that arrived after iOS 18, which must be linked as optional.
IOS26_FRAMEWORKS="DeclaredAgeRange FoundationModels"
# The longest one screen-tour test may run before it's stopped, so one that hangs can't hold up the rest.
TOUR_TEST_ALLOWANCE=600
# The longest one UI test may run before it fails and runs again; CI's slower runners set more.
UI_TEST_ALLOWANCE="${UI_TEST_ALLOWANCE:-120}"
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
    weaklinks
}

# Fails when a framework newer than iOS 18 is linked as required, which would stop the app opening on iOS 18 at all.
weaklinks() {
    local app="$BUILD_DIR/derived/Build/Products/Debug-iphonesimulator/$SCHEME.app" binary framework kind status=0
    for binary in "$app/$SCHEME" "$app/$SCHEME.debug.dylib"; do
        [[ -f "$binary" ]] || continue
        for framework in $IOS26_FRAMEWORKS; do
            kind="$(otool -l "$binary" | awk -v name="/$framework.framework/" '$1 == "cmd" { cmd = $2 } $1 == "name" && index($2, name) { print cmd }')"
            if [[ "$kind" == "LC_LOAD_WEAK_DYLIB" ]]; then
                echo "$framework is optional in $(basename "$binary")"
            elif [[ -n "$kind" ]]; then
                echo "$framework is linked as required in $(basename "$binary"); add -weak_framework $framework to OTHER_LDFLAGS" >&2
                status=1
            fi
        done
    done
    return "$status"
}

simulator() { xcrun simctl bootstatus "$SIMULATOR_NAME" -b; }

# Shuts every simulator down and deletes the UI test pools, so the next run clones fresh ones: for a pool whose simulator has
# started refusing to launch the test runner ("denied by service delegate").
freshsimulators() {
    xcrun simctl shutdown all
    xcrun simctl list devices | grep -E " UI [0-9]+ \(" | grep -oE '[0-9A-F-]{36}' | while read -r udid; do xcrun simctl delete "$udid"; done
}

# Simulators to run UI tests on at once: one per performance core and one per 3 GB of memory, at most 8 (UI_WORKERS
# overrides). More simulators than that only make each test slower.
ui_workers() {
    if [[ -n "${UI_WORKERS:-}" ]]; then
        echo "$UI_WORKERS"
        return
    fi
    local cores memory workers
    cores="$(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null || sysctl -n hw.physicalcpu)"
    memory="$(($(sysctl -n hw.memsize) / 1073741824 / 3))"
    workers="$cores"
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

# Runs the UI tests on a booted pool of clones of the simulator at once, each taking a share of the classes balanced by how
# long they last took; .verify/only-testing narrows the run and UI_SHARD=2/5 runs the second of five shares.
ui() {
    local bundle="$BUILD_DIR/ui.xcresult" status=0 workers entries destinations=() pids=() parts=() selection=() n shard xctestrun
    workers="$(ui_workers)"
    xctestrun="$(find "$BUILD_DIR/derived/Build/Products" -maxdepth 1 -name "${SCHEME}_*.xctestrun" | head -1)"
    [[ -n "$xctestrun" ]] || { echo "No built UI tests; run ./scripts/verify.sh build first." >&2; return 1; }
    rm -rf "$bundle" "$BUILD_DIR"/ui-*.xcresult "$BUILD_DIR"/"$UI_SHARES"-*/Build/ProfileData
    [[ -s .verify/only-testing ]] && selection+=(--only .verify/only-testing)
    [[ -n "${UI_SHARD:-}" ]] && selection+=("$UI_SHARD")
    # A narrowed run needs no more simulators than it has tests.
    entries="$(python3 scripts/ui-shard.py ${selection[@]+"${selection[@]}"} 1/1 | wc -l)"
    ((workers > entries)) && workers="$((entries > 0 ? entries : 1))"
    # A pool of clones of the main simulator kept booted between runs; each runs its share straight from the build. The
    # screen tour's simulators are shut down first, in case a tour stopped before it could.
    python3 scripts/tour-simulators.py shutdown
    for id in $(python3 scripts/simulator-pool.py "$SIMULATOR_NAME" "$workers"); do destinations+=("id=$id"); done
    ((${#destinations[@]} > 0)) || { echo "No simulators to test on" >&2; return 1; }
    echo "Running UI tests on ${#destinations[@]} simulator(s): $(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null || sysctl -n hw.physicalcpu) performance cores, $(($(sysctl -n hw.memsize) / 1073741824)) GB memory"
    for n in $(seq 1 "${#destinations[@]}"); do
        shard=()
        while IFS= read -r test; do [[ -n "$test" ]] && shard+=("$test"); done < <(
            python3 scripts/ui-shard.py --times scripts/ui-test-seconds.json --times "$BUILD_DIR/ui-test-seconds.json" ${selection[@]+"${selection[@]}"} "$n/${#destinations[@]}"
        )
        ((${#shard[@]} > 0)) || continue
        parts+=("$BUILD_DIR/ui-$n.xcresult")
        # caffeinate keeps the Mac awake until the run ends, so sleep can't cut a long run short.
        # Each share runs straight from the build's .xctestrun, on its simulator itself rather than on clones of it, and
        # keeps its coverage profile in its own folder for uicoverage. A test gets UI_TEST_ALLOWANCE and one retry, since the
        # simulator's accessibility audit now and then never returns.
        (
            set -o pipefail
            caffeinate -i xcodebuild test-without-building -xctestrun "$xctestrun" -destination "${destinations[n - 1]}" \
                -derivedDataPath "$BUILD_DIR/$UI_SHARES-$n" -resultBundlePath "$BUILD_DIR/ui-$n.xcresult" \
                -enableCodeCoverage YES -parallel-testing-enabled NO \
                -test-timeouts-enabled YES -default-test-execution-time-allowance "$UI_TEST_ALLOWANCE" -retry-tests-on-failure -test-iterations 2 \
                "${shard[@]}" 2>&1 | quiet | pretty
        ) &
        pids+=("$!")
    done
    for pid in "${pids[@]}"; do wait "$pid" || status=$?; done
    for n in "${!parts[@]}"; do [[ -d "${parts[n]}" ]] || unset 'parts[n]'; done
    parts=(${parts[@]+"${parts[@]}"})
    ((${#parts[@]} > 0)) || { echo "No UI test results were written" >&2; return 1; }
    if ((${#parts[@]} == 1)); then
        mv "${parts[0]}" "$bundle"
    else
        xcrun xcresulttool merge "${parts[@]}" --output-path "$bundle" >/dev/null
        rm -rf "${parts[@]}"
    fi
    xcrun xcresulttool get test-results tests --path "$bundle" --compact > "$BUILD_DIR/ui-tests.json"
    python3 scripts/print-test-timings.py record "$BUILD_DIR/ui-tests.json"
    [ "$status" -eq 0 ] || failures
    return "$status"
}

# One run of the screen tour on a simulator: its name, then the appearance, text size, and Increased Contrast it uses. Fails
# when the tour does, after putting Increased Contrast back and keeping whatever screens it saved.
tour() {
    local udid="$1" name="$2" xctestrun="$6" out=".verify/screens/$2" tests=() test status=0
    # .verify/only-tour can name the tour's tests to run, one per line, such as testShowDetail.
    if [[ -s .verify/only-tour ]]; then
        while IFS= read -r test; do [[ -n "$test" ]] && tests+=("-only-testing:tv-box-nativeUITests/ScreenTourUITests/$test"); done < .verify/only-tour
    else
        tests=("-only-testing:tv-box-nativeUITests/ScreenTourUITests")
    fi
    xcrun simctl ui "$udid" increase_contrast "$5"
    # The status bar Apple's own screenshots show, so the tour's shots can go straight to the App Store.
    xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100 \
        --cellularMode active --cellularBars 4 --wifiBars 3 --dataNetwork wifi
    rm -rf "$BUILD_DIR/tour-$name.xcresult" "$out"
    # With .verify/record present, the tour is also filmed, to catch jumps and flickers a screenshot can't show.
    local recorder=""
    if [[ -f .verify/record ]]; then
        mkdir -p .verify/recordings
        xcrun simctl io "$udid" recordVideo --codec h264 --force ".verify/recordings/$name.mp4" >/dev/null 2>&1 &
        recorder="$!"
    fi
    TEST_RUNNER_TVBOX_TOUR_APPEARANCE="$3" TEST_RUNNER_TVBOX_TOUR_TEXT="$4" caffeinate -i xcodebuild test-without-building \
        -xctestrun "$xctestrun" -destination "id=$udid" -derivedDataPath "$BUILD_DIR/tour-$name" \
        -resultBundlePath "$BUILD_DIR/tour-$name.xcresult" -parallel-testing-enabled NO \
        -test-timeouts-enabled YES -default-test-execution-time-allowance "$TOUR_TEST_ALLOWANCE" \
        "${tests[@]}" >"$BUILD_DIR/tour-$name.log" 2>&1 || status=$?
    if [[ -n "$recorder" ]]; then
        kill -INT "$recorder" 2>/dev/null || true
        wait "$recorder" 2>/dev/null || true
    fi
    xcrun simctl ui "$udid" increase_contrast disabled
    if [[ -d "$BUILD_DIR/tour-$name.xcresult" ]]; then
        xcrun xcresulttool export attachments --path "$BUILD_DIR/tour-$name.xcresult" --output-path "$out" >/dev/null
        python3 scripts/name-attachments.py "$out"
    else
        echo "$name: the tour wrote no results; see $BUILD_DIR/tour-$name.log" >&2
    fi
    mkdir -p "$out" && grep -h 'error:' "$BUILD_DIR/tour-$name.log" > "$out/failed-steps.txt" || true
    # The whole log too, for a tour that fails without a failed step, such as one that runs out of time.
    cp "$BUILD_DIR/tour-$name.log" "$out/tour.log" 2>/dev/null || true
    echo "$name: $(find "$out" -name 'screen-*' 2>/dev/null | wc -l | tr -d ' ') screens, $(wc -l < "$out/failed-steps.txt" | tr -d ' ') failed steps"
    return "$status"
}

# Tours every screen on the smallest and largest iPhones, light and dark, at the default and the largest text sizes, and with
# Increased Contrast, keeping each screen's screenshot, accessibility tree, and audit findings in .verify/screens/<setup>.
screens() {
    local xctestrun size ids=() pids=() n=0 failed=0
    xctestrun="$(find "$BUILD_DIR/derived/Build/Products" -maxdepth 1 -name "${SCHEME}_*.xctestrun" | head -1)"
    [[ -n "$xctestrun" ]] || { echo "No built UI tests; run ./scripts/verify.sh build first." >&2; return 1; }
    [[ -s .verify/only-screens ]] || rm -rf .verify/screens
    # Each line: size, name, appearance, text size, Increased Contrast.
    local setups=(
        "large large-light light default disabled" "large large-dark dark default disabled"
        "large large-light-largest light largest disabled" "large large-dark-largest dark largest disabled"
        "large large-light-contrast light default enabled" "large large-dark-contrast dark default enabled"
        "small small-light light default disabled" "small small-dark dark default disabled"
        "small small-light-largest light largest disabled" "small small-dark-largest dark largest disabled"
    )
    # .verify/only-screens can name the setups to run, one per line; the medium iPhone, iPad, and iPhone Duo ones run only when named.
    if [[ -s .verify/only-screens ]]; then
        local wanted=() setup
        for setup in "${setups[@]}" "medium medium-light light default disabled" "medium medium-dark dark default disabled" \
            "ipad ipad-light light default disabled" "ipad ipad-dark dark default disabled" \
            "duo duo-light light default disabled" "duo duo-dark dark default disabled"; do
            read -r _ name _ <<<"$setup"
            grep -qx "$name" .verify/only-screens && wanted+=("$setup")
        done
        setups=(${wanted[@]+"${wanted[@]}"})
    fi
    for size in large medium small ipad duo; do
        printf '%s\n' "${setups[@]}" | grep -q "^$size " || continue
        python3 scripts/tour-simulators.py shutdown-all
        ids=()
        while IFS= read -r id; do ids+=("$id"); done < <(
            python3 scripts/tour-simulators.py "$size" "$(printf '%s\n' "${setups[@]}" | grep -c "^$size ")"
        )
        n=0
        for setup in "${setups[@]}"; do
            read -r kind name appearance text contrast <<<"$setup"
            [[ "$kind" == "$size" ]] || continue
            tour "${ids[n]}" "$name" "$appearance" "$text" "$contrast" "$xctestrun" &
            pids+=("$!")
            n=$((n + 1))
        done
        for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
        pids=()
    done
    python3 scripts/tour-simulators.py shutdown
    return "$failed"
}

# Times the launch and scrolling (with hitches) of the longest screens on one simulator, then prints each measurement.
perf() {
    local xctestrun id bundle="$BUILD_DIR/perf.xcresult"
    xctestrun="$(find "$BUILD_DIR/derived/Build/Products" -maxdepth 1 -name "${SCHEME}_*.xctestrun" | head -1)"
    [[ -n "$xctestrun" ]] || { echo "No built UI tests; run ./scripts/verify.sh build first." >&2; return 1; }
    id="$(python3 scripts/simulator-pool.py "$SIMULATOR_NAME" 1)"
    rm -rf "$bundle"
    TEST_RUNNER_TVBOX_PERF=1 caffeinate -i xcodebuild test-without-building -xctestrun "$xctestrun" -destination "id=$id" \
        -derivedDataPath "$BUILD_DIR/perf" -resultBundlePath "$bundle" -parallel-testing-enabled NO \
        -only-testing:tv-box-nativeUITests/PerformanceUITests 2>&1 | quiet | pretty
    xcrun xcresulttool get test-results metrics --path "$bundle" --compact | python3 scripts/print-metrics.py
}

# Archives a Release build for TestFlight, numbered by the time it was made so every upload is newer than the last.
archive() {
    xcodebuild archive -project "$PROJECT" -scheme "$SCHEME" -configuration Release -destination "generic/platform=iOS" \
        -archivePath "$BUILD_DIR/TVBox.xcarchive" -allowProvisioningUpdates CURRENT_PROJECT_VERSION="$(date +%Y%m%d%H%M)" | pretty
}

# Uploads the last archive to App Store Connect for TestFlight, signed for distribution by Xcode's own account.
upload() {
    xcodebuild -exportArchive -archivePath "$BUILD_DIR/TVBox.xcarchive" -exportOptionsPlist Config/ExportOptions.plist \
        -exportPath "$BUILD_DIR/export" -allowProvisioningUpdates | pretty
}

# Copies this Mac's measured seconds per UI test into the checked-in seed, so other Macs and CI balance their shares by them.
seed() { cp "$BUILD_DIR/ui-test-seconds.json" scripts/ui-test-seconds.json; }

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

# Lists the tests of the last UI run that waited on lookups of elements that weren't there, the most time lost first.
lookups() {
    local bundle="$BUILD_DIR/ui.xcresult" tests="$BUILD_DIR/ui-tests.json"
    xcrun xcresulttool get test-results tests --path "$bundle" --compact > "$tests"
    for id in $(python3 scripts/print-test-timings.py all "$tests"); do
        xcrun xcresulttool get test-results activities --path "$bundle" --test-id "$id" --compact |
            python3 scripts/print-test-timings.py lookups "$id"
    done | sort -rn
}

# Checks how much of the app's own code the last full UI run reached, from the coverage profiles of every simulator's share.
uicoverage() {
    local app="$BUILD_DIR/derived/Build/Products/Debug-iphonesimulator/$SCHEME.app" binaries=()
    local profiles
    # The iOS 27 run's shares and, after legacyui, the iOS 18 run's, so a fallback only iOS 18 reaches counts as covered.
    shopt -s nullglob
    profiles=("$BUILD_DIR"/share-*/Build/ProfileData/*/Coverage.profdata "$BUILD_DIR"/share18-*/Build/ProfileData/*/Coverage.profdata)
    shopt -u nullglob
    xcrun llvm-profdata merge -sparse "${profiles[@]}" -o "$BUILD_DIR/ui.profdata"
    for binary in "$app/$SCHEME" "$app/$SCHEME.debug.dylib"; do
        if [[ -f "$binary" ]]; then binaries+=("$binary"); fi
    done
    python3 scripts/check-ui-coverage.py "$UI_COVERAGE_MIN" "$BUILD_DIR/ui.profdata" "${binaries[@]}"
}

# Exports the screenshots and other attachments of the last UI test run into .verify/attachments.
attachments() {
    rm -rf .verify/attachments
    xcrun xcresulttool export attachments --path "$BUILD_DIR/ui.xcresult" --output-path .verify/attachments
}

# Prints every failure recorded in the last UI test run and the steps each failed test took, keeping what it saw when it
# failed in .verify/failures.
failures() {
    local bundle="$BUILD_DIR/ui.xcresult" tests="$BUILD_DIR/ui-tests.json"
    xcrun xcresulttool get test-results tests --path "$bundle" --compact > "$tests"
    python3 scripts/print-test-failures.py messages < "$tests"
    rm -rf .verify/failures
    for id in $(python3 scripts/print-test-failures.py ids < "$tests"); do
        xcrun xcresulttool get test-results activities --path "$bundle" --test-id "$id" --compact |
            python3 scripts/print-test-timings.py steps "$id"
        mkdir -p ".verify/failures/${id//\//-}"
        xcrun xcresulttool export attachments --path "$bundle" --test-id "$id" \
            --output-path ".verify/failures/${id//\//-}" >/dev/null 2>&1 || true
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

# Starts Docker Desktop when its daemon isn't answering, then waits up to two minutes for it, since the local stack runs in it.
docker_ready() {
    docker info >/dev/null 2>&1 && return 0
    open -a Docker 2>/dev/null || return 1
    for _ in $(seq 1 60); do
        sleep 2
        docker info >/dev/null 2>&1 && return 0
    done
    return 1
}

backend() {
    # Homebrew keeps libpq's psql off the PATH, so use it from its own folder when it's installed that way.
    command -v brew >/dev/null && [ -x "$(brew --prefix libpq 2>/dev/null)/bin/psql" ] && PATH="$(brew --prefix libpq)/bin:$PATH"
    for tool in docker supabase deno psql; do
        command -v "$tool" >/dev/null || { echo "Missing $tool; see the Backend tests section of the README." >&2; return 1; }
    done
    deno lint supabase/functions
    docker_ready || { echo "Docker isn't running; start Docker Desktop and try again." >&2; return 1; }
    supabase start -x studio,imgproxy,mailpit,logflare,vector
    # A fresh database each run, so an edited migration or rows left by an earlier run can't make the tests pass here only.
    supabase db reset --local
    eval "$(supabase status -o env)"
    mkdir -p "$BUILD_DIR"
    # The Edge Runtime boots while the SQL tests run, then the run waits only until it answers.
    supabase functions serve >"$BUILD_DIR/functions.log" 2>&1 &
    # The local stack stops when the tests end, so its containers don't slow the UI tests that run next.
    trap 'kill $! 2>/dev/null; supabase stop >/dev/null 2>&1' EXIT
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

# Renders an Icon Composer bundle in each home-screen appearance as <prefix><rendition>.png, using Icon Composer's own renderer.
render_icon() {
    local bundle="$1" prefix="$2" ictool rendition
    ictool="$(dirname "$(xcode-select -p)")/Applications/Icon Composer.app/Contents/Executables/ictool"
    for rendition in Default Dark TintedLight TintedDark ClearLight ClearDark; do
        "$ictool" "$bundle" --export-image --output-file "$prefix$rendition.png" \
            --platform iOS --rendition "$rendition" --width 1024 --height 1024 --scale 1 || return 1
    done
}

# Renders the app icon into .verify/icon and redraws the in-app copy from the same source, so screens always match it.
icon() {
    local mark=Packages/TVBoxKit/Sources/TVBoxDesignSystem/Resources/Brand.xcassets/AppMark.imageset
    rm -rf .verify/icon && mkdir -p .verify/icon
    render_icon tv-box-native/AppIcon.icon .verify/icon/ || return 1
    # The largest in-app copy is 120 points, so 360 pixels covers a 3x screen.
    sips -Z 360 .verify/icon/Default.png --out "$mark/AppMark-light.png" >/dev/null || return 1
    sips -Z 360 .verify/icon/Dark.png --out "$mark/AppMark-dark.png" >/dev/null || return 1
    ls .verify/icon
}

# Installs the iOS 18 simulator runtime if it's missing and makes the iPhone the iOS 18 runs use.
legacyruntime() {
    local version runtime
    if ! xcrun simctl list runtimes | grep -q "^iOS 18"; then
        for version in $IOS18_RUNTIME_VERSIONS; do
            xcodebuild -downloadPlatform iOS -buildVersion "$version" && break
        done
    fi
    runtime="$(xcrun simctl list runtimes | awk '/^iOS 18/ {print $NF}' | tail -1)"
    [[ -n "$runtime" ]] || { echo "No iOS 18 runtime installed" >&2; return 1; }
    xcrun simctl list devices | grep -q "$IOS18_SIMULATOR (" || xcrun simctl create "$IOS18_SIMULATOR" "iPhone 16 Pro Max" "$runtime"
    xcrun simctl list devices | grep "$IOS18_SIMULATOR"
}

# The whole UI suite again on iOS 18, from the same build, keeping its coverage apart for uicoverage to merge.
legacyui() {
    SIMULATOR_NAME="$IOS18_SIMULATOR" UI_SHARES=share18 ui
}

# The App Store screenshots, with real artwork, on iOS 18 in light and dark, into .verify/screens/ios18-light and -dark.
legacyscreens() {
    local xctestrun udid status=0
    xctestrun="$(find "$BUILD_DIR/derived/Build/Products" -maxdepth 1 -name "${SCHEME}_*.xctestrun" | head -1)"
    [[ -n "$xctestrun" ]] || { echo "No built UI tests; run ./scripts/verify.sh build first." >&2; return 1; }
    udid="$(xcrun simctl list devices | grep "$IOS18_SIMULATOR (" | head -1 | grep -oE '[0-9A-F-]{36}')"
    [[ -n "$udid" ]] || { echo "No iOS 18 simulator; run ./scripts/verify.sh legacyruntime first." >&2; return 1; }
    xcrun simctl boot "$udid" 2>/dev/null || true
    xcrun simctl bootstatus "$udid" -b
    tour "$udid" ios18-light light default disabled "$xctestrun" || status=1
    tour "$udid" ios18-dark dark default disabled "$xctestrun" || status=1
    return "$status"
}

# Lists the simulator runtimes and devices installed, such as the iOS 18 one the app also has to run on.
runtimes() {
    xcrun simctl list runtimes
    xcrun simctl list devices available | grep -E "^-- |iPhone" | head -40
}

# Renders each icon idea in .verify/icon-options/<name>.icon beside it as <name>-<rendition>.png, to compare before choosing.
icons() {
    local bundle
    for bundle in .verify/icon-options/*.icon; do
        render_icon "$bundle" "${bundle%.icon}-" || return 1
    done
    ls .verify/icon-options
}

run() {
    printf '\n==> %s\n' "$1"
    "$1"
}

case "${1:-all}" in
    setup | generate | lint | package | coverage | build | simulator | ui | uicoverage | failures | timings | seed | screens | perf | archive | upload | lookups | attachments | icon | icons | runtimes | legacyruntime | legacyui | legacyscreens | weaklinks | freshsimulators | backend | deadcode) run "$1" ;;
    all)
        run lint
        run coverage
        run build
        run ui
        run uicoverage
        run deadcode
        ;;
    *)
        echo "usage: $0 [setup|generate|lint|package|coverage|build|simulator|ui|uicoverage|failures|timings|seed|screens|perf|archive|upload|lookups|attachments|icon|icons|backend|deadcode|all]" >&2
        exit 2
        ;;
esac
