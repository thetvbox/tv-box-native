#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=latest}"
SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 18 Pro Max}"
# Every iOS the app supports, each as: its version, the simulator its UI tests and screenshots run on, that simulator's iPhone,
# and the runtimes Apple offers for it, newest first. Every UI test run and screen tour covers all of them together.
SYSTEMS=(
    "18|iPhone 16 Pro Max iOS 18|iPhone 16 Pro Max|18.7 18.6 18.5 18.4 18.3 18.2 18.1 18.0"
    "26|iPhone 17 Pro Max iOS 26|iPhone 17 Pro Max|26.4 26.3 26.2 26.1 26.0"
    "27|$SIMULATOR_NAME|$SIMULATOR_NAME|"
)
# CI gives each supported iOS its own runners with UI_SYSTEM=18 and so on, and .verify/only-systems can name some, one per line,
# to narrow a local run while fixing something only they show.
wanted_systems="${UI_SYSTEM:-}"
if [[ -z "$wanted_systems" && -s .verify/only-systems ]]; then wanted_systems="$(cat .verify/only-systems)"; fi
if [[ -n "$wanted_systems" ]]; then
    narrowed=()
    for system in "${SYSTEMS[@]}"; do
        if grep -qx "${system%%|*}" <<<"$wanted_systems"; then narrowed+=("$system"); fi
    done
    ((${#narrowed[@]} > 0)) || { echo "No supported iOS matches $wanted_systems" >&2; exit 2; }
    SYSTEMS=("${narrowed[@]}")
fi
# Frameworks the app uses that arrived after iOS 18, which must be linked as optional.
IOS26_FRAMEWORKS="DeclaredAgeRange FoundationModels"
# The permissions the app asks for: Smart Import's scan, the app lock, and Save Image on the Year in Review card.
PERMISSION_KEYS="NSCameraUsageDescription NSFaceIDUsageDescription NSPhotoLibraryAddUsageDescription"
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
    weaklinks || return
    permissions "$BUILD_DIR/derived/Build/Products/Debug-iphonesimulator/$SCHEME.app/Info.plist"
}

# Fails when an app's Info.plist lacks the words for a permission the app asks for, since iOS ends the app instead of asking.
# The Simulator has no camera, so no UI test can catch a missing one.
permissions() {
    local plist="$1" key status=0
    for key in $PERMISSION_KEYS; do
        if [[ -z "$(plutil -extract "$key" raw -o - "$plist" 2>/dev/null)" ]]; then
            echo "$key is missing from $plist; add INFOPLIST_KEY_$key to project.yml" >&2
            status=1
        fi
    done
    ((status == 0)) && echo "Every permission has its words in $(basename "$(dirname "$plist")")"
    return "$status"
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

# Runs the UI tests on every supported iOS at once, the simulators split evenly between them (with fewer simulators than systems,
# as on CI, the systems take turns), then merges the results into one. .verify/only-testing narrows the run and UI_SHARD=2/5
# runs the second of five shares on each system.
ui() {
    local bundle="$BUILD_DIR/ui.xcresult" status=0 workers each entries system version name pids=() parts=() selection=() xctestrun
    workers="$(ui_workers)"
    xctestrun="$(find "$BUILD_DIR/derived/Build/Products" -maxdepth 1 -name "${SCHEME}_*.xctestrun" | head -1)"
    [[ -n "$xctestrun" ]] || { echo "No built UI tests; run ./scripts/verify.sh build first." >&2; return 1; }
    rm -rf "$bundle" "$BUILD_DIR"/ui-*.xcresult "$BUILD_DIR"/share*-*/Build/ProfileData
    [[ -s .verify/only-testing ]] && selection+=(--only .verify/only-testing)
    [[ -n "${UI_SHARD:-}" ]] && selection+=("$UI_SHARD")
    # A narrowed run needs no more simulators on each system than it has tests.
    entries="$(python3 scripts/ui-shard.py ${selection[@]+"${selection[@]}"} 1/1 | wc -l)"
    each="$((workers / ${#SYSTEMS[@]}))"
    ((each < 1)) && each=1
    ((each > entries)) && each="$((entries > 0 ? entries : 1))"
    # The screen tour's simulators are shut down first, in case a tour stopped before it could.
    python3 scripts/tour-simulators.py shutdown
    echo "Running UI tests on iOS $(printf '%s\n' "${SYSTEMS[@]}" | cut -d'|' -f1 | paste -sd, -) with $each simulator(s) each: $(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null || sysctl -n hw.physicalcpu) performance cores, $(($(sysctl -n hw.memsize) / 1073741824)) GB memory"
    for system in "${SYSTEMS[@]}"; do
        IFS='|' read -r version name _ <<<"$system"
        if ((workers >= ${#SYSTEMS[@]})); then
            ui_system "$version" "$name" "$each" &
            pids+=("$!")
        else
            ui_system "$version" "$name" "$each" || status=$?
        fi
    done
    for pid in "${pids[@]}"; do wait "$pid" || status=$?; done
    shopt -s nullglob
    parts=("$BUILD_DIR"/ui-*.xcresult)
    shopt -u nullglob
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

# One line per finished test as the run goes, and each failure's message, marked with the iOS it ran on; xcbeautify can't
# mark them, as it holds its output back when writing to another command.
progress() {
    awk -v os="iOS $1" '
        /Test [Cc]ase .*(passed|failed|skipped)/ {
            name = $0
            sub(/.*[ .]test/, "test", name)
            sub(/[]()'"'"'].*/, "", name)
            mark = $0 ~ / passed/ ? "✔" : ($0 ~ / skipped/ ? "↷" : "✖")
            took = match($0, /\([0-9.]+ seconds\)/) ? " " substr($0, RSTART, RLENGTH) : ""
            print "[" os "]     " mark " " name took
            fflush()
            next
        }
        / error: |^Executed |encountered an error|Testing failed/ { print "[" os "] " $0; fflush() }
    '
}

# Runs ui's tests on one supported iOS: on a pool of clones of its simulator kept booted between runs, each clone taking a share
# of the classes balanced by how long they last took, and each line of the log marked with the iOS it ran on.
ui_system() {
    local version="$1" name="$2" count="$3" destinations=() pids=() shard=() id n status=0
    for id in $(python3 scripts/simulator-pool.py "$name" "$count"); do destinations+=("id=$id"); done
    ((${#destinations[@]} > 0)) || { echo "No iOS $version simulator; run ./scripts/verify.sh runtimes first." >&2; return 1; }
    for n in $(seq 1 "${#destinations[@]}"); do
        shard=()
        while IFS= read -r test; do [[ -n "$test" ]] && shard+=("$test"); done < <(
            python3 scripts/ui-shard.py --times scripts/ui-test-seconds.json --times "$BUILD_DIR/ui-test-seconds.json" ${selection[@]+"${selection[@]}"} "$n/${#destinations[@]}"
        )
        ((${#shard[@]} > 0)) || continue
        # caffeinate keeps the Mac awake until the run ends, so sleep can't cut a long run short.
        # Each share runs straight from the build's .xctestrun, on its simulator itself rather than on clones of it, and
        # keeps its coverage profile in its own folder for uicoverage. A test gets UI_TEST_ALLOWANCE and one retry, since the
        # simulator's accessibility audit now and then never returns.
        (
            set -o pipefail
            caffeinate -i xcodebuild test-without-building -xctestrun "$xctestrun" -destination "${destinations[n - 1]}" \
                -derivedDataPath "$BUILD_DIR/share-$version-$n" -resultBundlePath "$BUILD_DIR/ui-$version-$n.xcresult" \
                -enableCodeCoverage YES -parallel-testing-enabled NO \
                -test-timeouts-enabled YES -default-test-execution-time-allowance "$UI_TEST_ALLOWANCE" -retry-tests-on-failure -test-iterations 2 \
                "${shard[@]}" 2>&1 | progress "$version"
        ) &
        pids+=("$!")
    done
    for pid in "${pids[@]}"; do wait "$pid" || status=$?; done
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
    # Every line of text cut short with a "…", by screen, in one place.
    (cd "$out" 2>/dev/null && grep -H . cut-*.txt > cut-off.txt) || true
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
        "ios18 ios18-light light default disabled" "ios18 ios18-dark dark default disabled"
        "ios26 ios26-light light default disabled" "ios26 ios26-dark dark default disabled"
    )
    # .verify/only-screens can name the setups to run, one per line; the medium iPhone, larger text, iPad, and iPhone Duo ones run only when named.
    if [[ -s .verify/only-screens ]]; then
        local wanted=() setup
        for setup in "${setups[@]}" "medium medium-light light default disabled" "medium medium-dark dark default disabled" \
            "medium medium-larger light larger disabled" "small small-larger dark larger disabled" \
            "ipad ipad-light light default disabled" "ipad ipad-dark dark default disabled" \
            "duo duo-light light default disabled" "duo duo-dark dark default disabled"; do
            read -r _ name _ <<<"$setup"
            grep -qx "$name" .verify/only-screens && wanted+=("$setup")
        done
        setups=(${wanted[@]+"${wanted[@]}"})
    fi
    for size in large medium small ipad duo ios18 ios26; do
        printf '%s\n' "${setups[@]}" | grep -q "^$size " || continue
        python3 scripts/tour-simulators.py shutdown-all
        ids=()
        while IFS= read -r id; do ids+=("$id"); done < <(tour_simulators "$size" "$(printf '%s\n' "${setups[@]}" | grep -c "^$size ")")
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

# Simulators for one size of screen tour: the sizes on the newest iOS, or iosNN for clones of that supported system's simulator.
tour_simulators() {
    local system
    if [[ "$1" == ios* ]]; then
        for system in "${SYSTEMS[@]}"; do
            [[ "$system" == "${1#ios}|"* ]] && python3 scripts/simulator-pool.py "$(cut -d'|' -f2 <<<"$system")" "$2"
        done
    else
        python3 scripts/tour-simulators.py "$1" "$2"
    fi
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
        -only-testing:tv-box-nativeUITests/PerformanceUITests -only-testing:tv-box-nativeUITests/PagePerformanceUITests 2>&1 | quiet | pretty
    xcrun xcresulttool get test-results metrics --path "$bundle" --compact | python3 scripts/print-metrics.py
}

# Archives a Release build for TestFlight, numbered by the time it was made so every upload is newer than the last.
archive() {
    xcodebuild archive -project "$PROJECT" -scheme "$SCHEME" -configuration Release -destination "generic/platform=iOS" \
        -archivePath "$BUILD_DIR/TVBox.xcarchive" -allowProvisioningUpdates CURRENT_PROJECT_VERSION="$(date +%Y%m%d%H%M)" | pretty || return
    permissions "$BUILD_DIR/TVBox.xcarchive/Products/Applications/$SCHEME.app/Info.plist"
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
    # Every supported system's shares, so a fallback only an older iOS reaches counts as covered.
    shopt -s nullglob
    profiles=("$BUILD_DIR"/share-*/Build/ProfileData/*/Coverage.profdata)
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
    # The local stack stops when the tests end, so its containers don't slow the UI tests that run next; a slip there fails nothing.
    trap 'kill $! 2>/dev/null || true; supabase stop >/dev/null 2>&1 || true' EXIT
    for sql in supabase/tests/*.sql; do
        psql "$DB_URL" -v ON_ERROR_STOP=1 -q -f "$sql"
    done
    functions_ready || { cat "$BUILD_DIR/functions.log" >&2; return 1; }
    rm -rf "$BUILD_DIR/deno-coverage"
    SUPABASE_URL="$API_URL" SUPABASE_ANON_KEY="$ANON_KEY" SUPABASE_SERVICE_ROLE_KEY="$SERVICE_ROLE_KEY" \
        deno test --allow-net --allow-env --allow-read=supabase/functions --coverage="$BUILD_DIR/deno-coverage" supabase/functions/tests/
    # Newer Deno counts helpers under tests/ unless told not to, so the tests' own files stay out of the measure.
    deno coverage --lcov --exclude='(test\.(js|mjs|ts|jsx|tsx)$)|/tests/' "$BUILD_DIR/deno-coverage" \
        | python3 scripts/check-backend-coverage.py "$BACKEND_COVERAGE_MIN"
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

# Downloads the first iOS runtime offered from a list of versions. Xcode 27 offers none before iOS 26, so an older Xcode's
# xcodebuild, or the xcodes tool, which reads Apple's open runtime catalog, fetches those.
download_runtime() {
    local offered developer
    for offered in "$@"; do xcodebuild -downloadPlatform iOS -buildVersion "$offered" && return 0; done
    for developer in /Applications/Xcode_26*.app /Applications/Xcode_16*.app; do
        [[ -d "$developer" ]] || continue
        for offered in "$@"; do
            DEVELOPER_DIR="$developer/Contents/Developer" xcodebuild -downloadPlatform iOS -buildVersion "$offered" && return 0
        done
    done
    command -v xcodes >/dev/null || return 1
    for offered in "$@"; do xcodes runtimes install "iOS $offered" && return 0; done
    return 1
}

# Installs the runtime of each supported iOS that's missing and makes the simulator its UI tests and screen tours run on, then
# lists what's installed.
runtimes() {
    local system version name kind versions runtime
    for system in "${SYSTEMS[@]}"; do
        IFS='|' read -r version name kind versions <<<"$system"
        xcrun simctl list runtimes | grep -q "^iOS $version" || download_runtime $versions
        runtime="$(xcrun simctl list runtimes | awk -v want="iOS $version" 'index($0, want) == 1 { print $NF }' | tail -1)"
        [[ -n "$runtime" ]] || { echo "No iOS $version runtime: add it in Xcode › Settings › Components" >&2; return 1; }
        xcrun simctl list devices | grep -q "    $name (" || xcrun simctl create "$name" "$kind" "$runtime"
    done
    xcrun simctl list runtimes
    xcrun simctl list devices available | grep -E "^-- |iPhone" | head -60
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
    setup | generate | lint | package | coverage | build | simulator | ui | uicoverage | failures | timings | seed | screens | perf | archive | upload | lookups | attachments | icon | icons | runtimes | weaklinks | freshsimulators | backend | deadcode) run "$1" ;;
    all)
        run lint
        run coverage
        run build
        run ui
        run uicoverage
        run deadcode
        ;;
    *)
        echo "usage: $0 [setup|generate|lint|package|coverage|build|simulator|ui|uicoverage|failures|timings|seed|screens|perf|archive|upload|lookups|attachments|icon|icons|runtimes|freshsimulators|backend|deadcode|all]" >&2
        exit 2
        ;;
esac
