#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=latest}"
SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 18 Pro Max}"
# Every iOS the app supports: its version, its simulator, that simulator's iPhone, and the runtimes Apple offers, newest first.
SYSTEMS=(
    "18|iPhone 16 Pro Max iOS 18|iPhone 16 Pro Max|18.7 18.6 18.5 18.4 18.3 18.2 18.1 18.0"
    "26|iPhone 17 Pro Max iOS 26|iPhone 17 Pro Max|26.4 26.3 26.2 26.1 26.0"
    "27|$SIMULATOR_NAME|$SIMULATOR_NAME|"
)
# .verify/only-systems can name some, one per line, to narrow a run while fixing something only they show.
if [[ -s .verify/only-systems ]]; then
    narrowed=()
    for system in "${SYSTEMS[@]}"; do
        if grep -qx "${system%%|*}" .verify/only-systems; then narrowed+=("$system"); fi
    done
    ((${#narrowed[@]} > 0)) || { echo "No supported iOS matches .verify/only-systems" >&2; exit 2; }
    SYSTEMS=("${narrowed[@]}")
fi
# Frameworks the app uses that arrived after iOS 18, which must be linked as optional.
IOS26_FRAMEWORKS="DeclaredAgeRange FoundationModels"
# The permissions the app asks for: the camera, the app lock, and Save Image on the Year in Review card.
PERMISSION_KEYS="NSCameraUsageDescription NSFaceIDUsageDescription NSPhotoLibraryAddUsageDescription"
# The longest one screen-tour test may run before it's stopped, so one that hangs can't hold up the rest.
TOUR_TEST_ALLOWANCE=600
# The longest one UI test may run before it fails and runs again.
UI_TEST_ALLOWANCE="${UI_TEST_ALLOWANCE:-120}"
# More simulators than this at once only make each test slower.
MOST_UI_WORKERS=6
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

package() {
    # A signing cut short leaves its half-made file behind, and every build after it refuses to sign.
    [[ -d "$BUILD_DIR/package" ]] && find "$BUILD_DIR/package" -name '*.cstemp' -type f -delete
    (cd Packages/TVBoxKit && swift test --enable-code-coverage --scratch-path "$BUILD_DIR/package")
}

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

# Fails when an app's Info.plist lacks the words for a permission it asks for, since iOS ends the app instead of asking.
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

# Deletes the UI test pools so the next run clones fresh ones, for a pool that has started refusing to launch the tests.
freshsimulators() {
    xcrun simctl shutdown all
    xcrun simctl list devices | grep -E " UI [0-9]+ \(" | grep -oE '[0-9A-F-]{36}' | while read -r udid; do xcrun simctl delete "$udid"; done
}

# Simulators to run UI tests on at once: one per performance core and per 3 GB of memory, unless UI_WORKERS or .verify/ui-workers says.
ui_workers() {
    if [[ -n "${UI_WORKERS:-}" || -s .verify/ui-workers ]]; then
        echo "${UI_WORKERS:-$(cat .verify/ui-workers)}"
        return
    fi
    local cores memory workers
    cores="$(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null || sysctl -n hw.physicalcpu)"
    memory="$(($(sysctl -n hw.memsize) / 1073741824 / 3))"
    workers="$cores"
    ((workers > memory)) && workers="$memory"
    ((workers > MOST_UI_WORKERS)) && workers="$MOST_UI_WORKERS"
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

# The last build's UI tests, ready to run without building again.
built_tests() {
    local found
    found="$(find "$BUILD_DIR/derived/Build/Products" -maxdepth 1 -name "${SCHEME}_*.xctestrun" 2>/dev/null | head -1)"
    [[ -n "$found" ]] || { echo "No built UI tests; run ./scripts/verify.sh build first." >&2; return 1; }
    echo "$found"
}

# The same tests taking a screenshot when one fails rather than filming every one, which slows a full run.
unfilmed() {
    local quiet_run
    quiet_run="$(dirname "$1")/unfilmed.xctestrun"
    python3 -c '
import plistlib, sys
run = plistlib.load(open(sys.argv[1], "rb"))
run["tv-box-nativeUITests"]["PreferredScreenCaptureFormat"] = "screenshots"
plistlib.dump(run, open(sys.argv[2], "wb"))' "$1" "$quiet_run" || return
    echo "$quiet_run"
}

# Writes the last UI run's tests and results as JSON, and prints where.
test_results() {
    xcrun xcresulttool get test-results tests --path "$BUILD_DIR/ui.xcresult" --compact > "$BUILD_DIR/ui-tests.json"
    echo "$BUILD_DIR/ui-tests.json"
}

# Runs every UI test once, spread over the supported systems and moved along one each day, so each runs on all of them in turn.
ui() { ui_run spread; }

# Runs every UI test on every supported system, for a release and for uicoverage.
uiall() { ui_run everywhere; }

# Runs UI tests on all the systems at once and merges the results; tests named in .verify/only-testing run on every system.
ui_run() {
    local spread="$1" bundle="$BUILD_DIR/ui.xcresult" status=0 workers count="${#SYSTEMS[@]}" place each entries version name pids=() parts=() narrowed=() xctestrun
    workers="$(ui_workers)"
    xctestrun="$(built_tests)" || return
    rm -rf "$bundle" "$BUILD_DIR"/ui-*.xcresult "$BUILD_DIR"/share*-*/Build/ProfileData
    if [[ -s .verify/only-testing ]]; then
        narrowed=(--only .verify/only-testing)
        spread=everywhere
    else
        xctestrun="$(unfilmed "$xctestrun")" || return
    fi
    entries="$(python3 scripts/ui-shard.py ${narrowed[@]+"${narrowed[@]}"} 1/1 | wc -l)"
    # The screen tour's simulators are shut down first, in case a tour stopped before it could.
    python3 scripts/simulators.py shutdown
    echo "Running UI tests ($spread) on iOS $(printf '%s\n' "${SYSTEMS[@]}" | cut -d'|' -f1 | paste -sd, -) with $workers simulators"
    for place in $(seq 1 "$count"); do
        IFS='|' read -r version name _ <<<"${SYSTEMS[place - 1]}"
        # The first systems take the simulators left over, and none takes more than it has tests.
        each="$((workers / count + (place <= workers % count ? 1 : 0)))"
        ((each < 1)) && each=1
        ((each > entries)) && each="$((entries > 0 ? entries : 1))"
        if ((workers >= count)); then
            ui_system "$version" "$name" "$each" "$place/$count" &
            pids+=("$!")
        else
            ui_system "$version" "$name" "$each" "$place/$count" || status=$?
        fi
    done
    for pid in ${pids[@]+"${pids[@]}"}; do wait "$pid" || status=$?; done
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
    python3 scripts/print-test-timings.py record "$(test_results)"
    [ "$status" -eq 0 ] || failures
    return "$status"
}

# One line per finished test and failure as the run goes, marked with the iOS it ran on.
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

# Runs one system's UI tests on a pool of its simulators, each taking a share that takes about as long as the others.
ui_system() {
    local version="$1" name="$2" count="$3" destinations=() pids=() shard=() selection=(${narrowed[@]+"${narrowed[@]}"}) id n status=0
    [[ "$spread" == spread ]] && selection+=(--system "$4" --turn "$(($(date +%s) / 86400))")
    for id in $(python3 scripts/simulators.py pool "$name" "$count"); do destinations+=("id=$id"); done
    ((${#destinations[@]} > 0)) || { echo "No iOS $version simulator; run ./scripts/verify.sh runtimes first." >&2; return 1; }
    for n in $(seq 1 "${#destinations[@]}"); do
        shard=()
        while IFS= read -r test; do [[ -n "$test" ]] && shard+=("$test"); done < <(
            python3 scripts/ui-shard.py --times scripts/ui-test-seconds.json --times "$BUILD_DIR/ui-test-seconds.json" ${selection[@]+"${selection[@]}"} "$n/${#destinations[@]}"
        )
        ((${#shard[@]} > 0)) || continue
        # Runs on the simulator itself with the Mac kept awake, and tries a failed test once more, since an audit can hang.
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

# One run of the screen tour on a simulator: its name, then the appearance, text size, and Increased Contrast it uses.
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

# Tours every screen on the smallest and largest iPhones and on iOS 18 and 26, keeping what each showed in .verify/screens/<setup>.
screens() {
    local xctestrun size ids=() pids=() n=0 failed=0
    xctestrun="$(built_tests)" || return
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
    # .verify/only-screens can name the setups to run, one per line; the medium iPhone, larger text, iPad, and Duo run only then.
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
        python3 scripts/simulators.py shutdown-all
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
    python3 scripts/simulators.py shutdown
    return "$failed"
}

# Simulators for one size of screen tour: the sizes on the newest iOS, or iosNN for clones of that supported system's simulator.
tour_simulators() {
    local system
    if [[ "$1" == ios* ]]; then
        for system in "${SYSTEMS[@]}"; do
            [[ "$system" == "${1#ios}|"* ]] && python3 scripts/simulators.py pool "$(cut -d'|' -f2 <<<"$system")" "$2"
        done
    else
        python3 scripts/simulators.py tour "$1" "$2"
    fi
}

# Times the launch and scrolling (with hitches) of the longest screens on one simulator, then prints each measurement.
perf() {
    local xctestrun id bundle="$BUILD_DIR/perf.xcresult"
    xctestrun="$(built_tests)" || return
    id="$(python3 scripts/simulators.py pool "$SIMULATOR_NAME" 1)"
    rm -rf "$bundle"
    TEST_RUNNER_TVBOX_PERF=1 caffeinate -i xcodebuild test-without-building -xctestrun "$xctestrun" -destination "id=$id" \
        -derivedDataPath "$BUILD_DIR/perf" -resultBundlePath "$bundle" -parallel-testing-enabled NO \
        -only-testing:tv-box-nativeUITests/PerformanceUITests -only-testing:tv-box-nativeUITests/PagePerformanceUITests 2>&1 | quiet | pretty
    xcrun xcresulttool get test-results metrics --path "$bundle" --compact | python3 scripts/print-metrics.py
}

# Rewrites the app's String Catalog from the words in its code, so none is missing or left over; packages keep theirs by hand.
strings() {
    local data=()
    xcodebuild build -project "$PROJECT" -scheme "$SCHEME" -destination "generic/platform=iOS Simulator" ARCHS=arm64 \
        -derivedDataPath "$BUILD_DIR/strings" -quiet SWIFT_EMIT_LOC_STRINGS=YES || return
    while IFS= read -r file; do data+=(--stringsdata "$file"); done < <(
        find "$BUILD_DIR/strings/Build/Intermediates.noindex" -path "*/$SCHEME.build/*" -name '*.stringsdata'
    )
    ((${#data[@]} > 0)) || { echo "No words found in the app" >&2; return 1; }
    xcrun xcstringstool sync tv-box-native/Localizable.xcstrings "${data[@]}"
}

# Archives a Release build for TestFlight, numbered by the time it was made so every upload is newer than the last.
archive() {
    # Made again first, so a version changed in project.yml is the one that's archived.
    generate || return
    xcodebuild archive -project "$PROJECT" -scheme "$SCHEME" -configuration Release -destination "generic/platform=iOS" \
        -archivePath "$BUILD_DIR/TVBox.xcarchive" -allowProvisioningUpdates CURRENT_PROJECT_VERSION="$(date +%Y%m%d%H%M)" | pretty || return
    permissions "$BUILD_DIR/TVBox.xcarchive/Products/Applications/$SCHEME.app/Info.plist"
}

# Archives the code as it is now and uploads it to App Store Connect for TestFlight, signed for distribution by Xcode's own account.
upload() {
    archive || return
    xcodebuild -exportArchive -archivePath "$BUILD_DIR/TVBox.xcarchive" -exportOptionsPlist Config/ExportOptions.plist \
        -exportPath "$BUILD_DIR/export" -allowProvisioningUpdates | pretty
}

# Copies this Mac's measured seconds per UI test into the checked-in seed, so other Macs and CI balance their shares by them.
seed() { cp "$BUILD_DIR/ui-test-seconds.json" scripts/ui-test-seconds.json; }

# Lists the last UI run's slowest tests and classes, and the steps inside the slowest tests, to keep the suite fast.
timings() {
    local bundle="$BUILD_DIR/ui.xcresult" tests
    tests="$(test_results)"
    python3 scripts/print-test-timings.py summary "$tests"
    for id in $(python3 scripts/print-test-timings.py slowest "$tests"); do
        xcrun xcresulttool get test-results activities --path "$bundle" --test-id "$id" --compact |
            python3 scripts/print-test-timings.py steps "$id"
    done
}

# Lists the tests of the last UI run that waited on lookups of elements that weren't there, the most time lost first.
lookups() {
    local bundle="$BUILD_DIR/ui.xcresult" tests
    tests="$(test_results)"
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

# Prints the last UI run's failures and the steps before each, keeping what each test saw in .verify/failures.
failures() {
    local bundle="$BUILD_DIR/ui.xcresult" tests
    tests="$(test_results)"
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
    supabase start -x studio,imgproxy,mailpit,logflare,vector,edge-runtime
    # A fresh database each run, so nothing left by an earlier one can make the tests pass here only.
    supabase db reset --local
    eval "$(supabase status -o env)"
    mkdir -p "$BUILD_DIR"
    # The local stack stops when the tests end, so its containers don't slow the UI tests that run next.
    trap 'supabase stop >/dev/null 2>&1 || true' EXIT
    for sql in supabase/tests/*.sql; do
        psql "$DB_URL" -v ON_ERROR_STOP=1 -q -f "$sql"
    done
    rm -rf "$BUILD_DIR/deno-coverage"
    SUPABASE_URL="$API_URL" SUPABASE_ANON_KEY="$ANON_KEY" SUPABASE_SERVICE_ROLE_KEY="$SERVICE_ROLE_KEY" \
        deno test --config supabase/functions/deno.json --allow-net --allow-env --allow-read=supabase/functions \
        --coverage="$BUILD_DIR/deno-coverage" supabase/functions/tests/
    # Newer Deno counts helpers under tests/ unless told not to, so the tests' own files stay out of the measure.
    deno coverage --lcov --exclude='(test\.(js|mjs|ts|jsx|tsx)$)|/tests/' "$BUILD_DIR/deno-coverage" \
        | python3 scripts/check-backend-coverage.py "$BACKEND_COVERAGE_MIN"
}

# Scans for unused code with the index the last build wrote.
scan() {
    periphery scan --skip-build --index-store-path "$BUILD_DIR/derived/Index.noindex/DataStore" --strict --quiet
}

deadcode() { build && scan; }

# Renders the app icon in each home-screen appearance into .verify/icon, and redraws the in-app copy from the same source.
icon() {
    local mark=Packages/TVBoxKit/Sources/TVBoxDesignSystem/Resources/Brand.xcassets/AppMark.imageset ictool rendition
    ictool="$(dirname "$(xcode-select -p)")/Applications/Icon Composer.app/Contents/Executables/ictool"
    rm -rf .verify/icon && mkdir -p .verify/icon
    for rendition in Default Dark TintedLight TintedDark ClearLight ClearDark; do
        "$ictool" tv-box-native/AppIcon.icon --export-image --output-file ".verify/icon/$rendition.png" \
            --platform iOS --rendition "$rendition" --width 1024 --height 1024 --scale 1 || return 1
    done
    # The largest in-app copy is 120 points, so 360 pixels covers a 3x screen.
    sips -Z 360 .verify/icon/Default.png --out "$mark/AppMark-light.png" >/dev/null || return 1
    sips -Z 360 .verify/icon/Dark.png --out "$mark/AppMark-dark.png" >/dev/null || return 1
    ls .verify/icon
}

# Downloads the first iOS runtime offered from a list of versions, from this Xcode, an older one, or the xcodes tool.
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

# Installs each supported iOS that's missing and makes its simulator, then lists what's installed.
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

run() {
    printf '\n==> %s\n' "$1"
    "$1"
}

STEPS="setup generate lint package coverage build ui uiall uicoverage failures timings lookups attachments seed screens perf strings archive upload icon runtimes weaklinks freshsimulators backend deadcode scan"

step="${1:-all}"
if [[ "$step" == all ]]; then
    for step in lint coverage build scan ui backend; do run "$step"; done
elif [[ " $STEPS " == *" $step "* ]]; then
    run "$step"
else
    echo "usage: $0 [${STEPS// /|}|all]" >&2
    exit 2
fi
