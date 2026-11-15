"""Checks the app's line coverage from UI tests: argv is the minimum, one share's xccov report, then every share's archive."""
import json
import sys
from collections import defaultdict

APP_SOURCES = ("/tv-box-native/tv-box-native/", "/Sources/TVBoxDesignSystem/")
PREVIEW_MARKERS = ("PreviewRegistry", "makePreview", "PreviewSamples")
DEVICE_ONLY_FILES = (
    "App/AppDelegate.swift",
    "App/Intents/AppWatchNext.swift",
    "Features/ShowDetail/CatchUp/OnDeviceCatchUpWriter.swift",
    "Features/Auth/PasskeyAuthorizer.swift",
    "Features/Notifications/NotificationCenterBadge.swift",
    "Features/Notifications/PushEnvironment+Build.swift",
    "Features/Notifications/SystemNotificationPermission.swift",
    "Features/Notifications/SystemRemoteRegistrar.swift",
    "Features/Shell/LocalDeviceAuthenticator.swift",
)
DEVICE_ONLY_FUNCTIONS = (
    "AppEnvironment.live",
    "DataServices.live",
    "NotificationLink.init(payload:)",
    "ShowHandoff.route(from:)",
    "AppRoutes.continueHandoff(_:)",
    "AppRoutes.openNotifications(at:)",
    "SignInView.signInWithAppleButton",
)


def covered_lines(archives):
    """Every executable line per file, and the lines any share of the run reached; xcresulttool's own merge loses lines."""
    executable, reached = defaultdict(set), defaultdict(set)
    for path in archives:
        with open(path) as file:
            for name, lines in json.load(file).items():
                for line in lines:
                    if line.get("isExecutable"):
                        executable[name].add(line["line"])
                        if line.get("executionCount", 0) > 0:
                            reached[name].add(line["line"])
    return executable, reached


def function_lines(function, executable):
    """Roughly a function's lines: the first of its executable-line count from where it starts, nested closures included."""
    after = sorted(line for line in executable if line >= function["lineNumber"])
    return after[: function["executableLines"]]


def ranges(lines):
    """15, 16, 17, 20 reads as 15-17, 20."""
    spans = []
    for line in sorted(lines):
        if spans and line == spans[-1][1] + 1:
            spans[-1][1] = line
        else:
            spans.append([line, line])
    return ", ".join(f"{start}-{end}" if end > start else f"{start}" for start, end in spans)


minimum = float(sys.argv[1])
with open(sys.argv[2]) as file:
    report = json.load(file)
executable, reached = covered_lines(sys.argv[3:])

covered = total = 0
gaps = []
for target in report["targets"]:
    for entry in target["files"]:
        path = entry["path"]
        if not any(source in path for source in APP_SOURCES) or path.endswith(DEVICE_ONLY_FILES):
            continue
        skipped = PREVIEW_MARKERS + DEVICE_ONLY_FUNCTIONS
        excluded = {
            line
            for function in entry["functions"]
            if any(marker in function["name"] for marker in skipped)
            for line in function_lines(function, executable[path])
        }
        lines = executable[path] - excluded
        missed = lines - reached[path]
        covered += len(lines) - len(missed)
        total += len(lines)
        if missed:
            gaps.append((len(missed), path.split("/tv-box-native/", 1)[1], ranges(missed)))

for uncovered, name, lines in sorted(gaps, key=lambda gap: (-gap[0], gap[1])):
    print(f"{uncovered:4d} uncovered  {name}  lines {lines}")

if total == 0:
    sys.exit("No app sources found in the coverage report")

percent = 100 * covered / total
print(f"App and design system line coverage from UI tests: {percent:.2f}% (minimum {minimum:.2f}%)")
sys.exit(0 if percent >= minimum else 1)
