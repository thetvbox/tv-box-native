"""Checks the app's line coverage from a UI test run and lists every line no test reached.

Usage: check-ui-coverage.py <minimum %> <merged .profdata> <binary> [<binary> ...]
The run's shares each leave a coverage profile; verify.sh merges them with llvm-profdata, so a line counts as reached when
any simulator's share reached it. xcresulttool's own merge of result bundles drops lines, so it isn't used here.
"""
import json
import pathlib
import re
import subprocess
import sys
from collections import defaultdict

APP_SOURCES = (pathlib.Path("tv-box-native"), pathlib.Path("Packages/TVBoxKit/Sources/TVBoxDesignSystem"))
# Previews, and the copies of properties' first values the compiler keeps beside the initializers that hold them.
PREVIEW_MARKERS = ("PreviewRegistry", "makePreview", "PreviewSamples", "PreviewAgeSignal", "variable initialization expression of")
# Files only a device runs, or only the App Store screenshots, which load real shows from TMDB outside the UI suite.
DEVICE_ONLY_FILES = (
    "App/AppDelegate.swift",
    "App/Intents/AppWatchNext.swift",
    # A failed button on a push, said while the app is closed.
    "App/PushActionFailure.swift",
    # Libraries only `verify.sh perf` and the App Store screenshots open.
    "App/Offline/OfflineAiringNowSeeds.swift",
    "App/Offline/OfflineFullYearSeeds.swift",
    "App/Offline/OfflineHeavySeeds.swift",
    "App/Offline/TourArtworkLoader.swift",
    "Features/AgeCheck/AppleAgeSignal.swift",
    "Features/ShowDetail/CatchUp/OnDeviceCatchUpWriter.swift",
    "Features/Auth/PasskeyAuthorizer.swift",
    "Features/Import/HistoryFilePicker.swift",
    "App/Intents/ShowVisualSearch.swift",
    "Features/Import/Reading/DocumentScanner.swift",
    "Features/Import/Reading/IntelligenceInterpreter.swift",
    "Features/Import/Reading/PhotosImportTile.swift",
    "Features/Search/Intelligence/SearchIntelligence+OnDevice.swift",
    # The camera; UI tests get a still picture instead.
    "Features/Search/Camera/CameraControls.swift",
    "Features/Search/Camera/CameraPreview.swift",
    "Features/Search/Camera/LiveCamera.swift",
    "Features/Home/Views/CalendarEventEditor.swift",
    "Features/Notifications/NotificationCenterBadge.swift",
    "Features/Notifications/PushEnvironment+Build.swift",
    "Features/Notifications/SystemNotificationPermission.swift",
    "Features/Notifications/SystemRemoteRegistrar.swift",
    "Features/Shell/LocalDeviceAuthenticator.swift",
    # A picture's camera, the system's photo picker, and Image Playground, which no simulator has or no test can answer.
    "Features/Picture/Sources/DevicePictureSources.swift",
    "Features/Picture/Sources/SelfieCamera.swift",
    "Adaptive/AdaptiveImagePlayground.swift",
    "Adaptive/ImagePlaygroundAnchor.swift",
)
# Code only a device runs: live services, system callbacks, system sheets a UI test can't answer, and VoiceOver's own actions.
DEVICE_ONLY_FUNCTIONS = (
    "AppleAgeGate.askApple(",
    "AgeGateBody.declaredAge(",
    "AppEnvironment.live",
    "DataServices.live",
    "DataServices.onDeviceCatchUp",
    "DataServices.tourCatalog",
    "DataServices.tourScores",
    "MemberCache.tmdb",
    "MemberCache.readAheadForLastMember(",
    "OfflineSearchInterpreter.person(",
    "ImportFormatsNote.intelligentNote.getter",
    "NotificationLink.init(payload:",
    "ShowHandoff.route(from:",
    "AppRoutes.continueHandoff(",
    "AppRoutes.openNotifications(at:",
    "AppRoutes.openSettings(",
    "AppRoutes.openWaitingNotifications(",
    "View.onDayChange(",
    "ShowCameraView.readPhoto(",
    "PictureSheet.sayUnreadable(",
    "PickedGlyph.image(",
    "isAccessibilityElement.setter",
    "SignInView.signInWithAppleButton",
    "SignInView.offerSavedPasskey",
    "TVBoxAppIntents.includedPackages",
    "StarRatingControl.adjust(",
    "PictureStage.adjustZoom(",
    "UIWindow.motionEnded(",
    "View.onShake(",
    "ShakeToReport.",
    "SearchCamera.start(",
    "SearchCamera.stop(",
    "SearchCamera.toggleLight(",
    # Compares a photo with TMDB's posters, which UI tests don't download; the live poster tour runs it.
    "PosterLikeness.distances(",
)


def llvm_cov(arguments, binaries, sources):
    objects = [binaries[0]] + [argument for binary in binaries[1:] for argument in ("-object", binary)]
    command = ["xcrun", "llvm-cov", "export", *arguments, *objects, *map(str, sources)]
    return subprocess.run(command, check=True, capture_output=True, text=True).stdout


def line_counts(profile, binaries, sources):
    """Each source file's executable lines and how often each ran, as llvm-cov counts lines."""
    counts, name = defaultdict(dict), ""
    for line in llvm_cov(["-format=lcov", f"-instr-profile={profile}"], binaries, sources).splitlines():
        kind, _, value = line.partition(":")
        if kind == "SF":
            name = value
        elif kind == "DA":
            number, hits = value.split(",")[:2]
            counts[name][int(number)] = int(hits)
    return counts


def demangled(names):
    """Swift symbols as readable names, such as `static AppEnvironment.live() -> AppEnvironment`."""
    symbols = [name.rsplit(":", 1)[-1] for name in names]
    output = subprocess.run(
        ["xcrun", "swift-demangle", "--simplified"], input="\n".join(symbols), check=True, capture_output=True, text=True
    ).stdout
    return dict(zip(names, output.splitlines()))


def excluded_lines(profile, binaries, sources):
    """The lines of previews and of code only a device runs, from each function's outermost region."""
    export = json.loads(llvm_cov([f"-instr-profile={profile}", "-skip-expansions"], binaries, sources))
    functions = export["data"][0]["functions"]
    names = demangled([function["name"] for function in functions])
    lines = defaultdict(set)
    for function in functions:
        name = names[function["name"]]
        if not any(marker in name for marker in PREVIEW_MARKERS + DEVICE_ONLY_FUNCTIONS):
            continue
        start, _, end = function["regions"][0][:3]
        lines[function["filenames"][0]].update(range(start, end + 1))
    return lines


def ranges(lines):
    """15, 16, 17, 20 reads as 15-17, 20."""
    spans = []
    for line in sorted(lines):
        if spans and line == spans[-1][1] + 1:
            spans[-1][1] = line
        else:
            spans.append([line, line])
    return ", ".join(f"{start}-{end}" if end > start else f"{start}" for start, end in spans)


def main():
    minimum, profile, binaries = float(sys.argv[1]), sys.argv[2], sys.argv[3:]
    sources = sorted(
        path.resolve()
        for root in APP_SOURCES
        for path in root.rglob("*.swift")
        if not re.search("|".join(map(re.escape, DEVICE_ONLY_FILES)), str(path))
    )
    counts = line_counts(profile, binaries, sources)
    excluded = excluded_lines(profile, binaries, sources)
    covered = total = 0
    gaps = []
    for name, lines in counts.items():
        counted = {number: hits for number, hits in lines.items() if number not in excluded[name]}
        missed = [number for number, hits in counted.items() if hits == 0]
        covered += len(counted) - len(missed)
        total += len(counted)
        if missed:
            gaps.append((len(missed), str(pathlib.Path(name).relative_to(pathlib.Path.cwd())), ranges(missed)))
    for uncovered, name, lines in sorted(gaps, key=lambda gap: (-gap[0], gap[1])):
        print(f"{uncovered:4d} uncovered  {name}  lines {lines}")
    if total == 0:
        sys.exit("No app sources found in the coverage profile")
    percent = 100 * covered / total
    print(f"App and design system line coverage from UI tests: {percent:.2f}% (minimum {minimum:.2f}%)")
    sys.exit(0 if percent >= minimum else 1)


if __name__ == "__main__":
    main()
