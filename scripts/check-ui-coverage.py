import json
import sys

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

minimum = float(sys.argv[1])
report = json.load(sys.stdin)

covered = total = 0
gaps = []
for target in report["targets"]:
    for entry in target["files"]:
        if not any(source in entry["path"] for source in APP_SOURCES) or entry["path"].endswith(DEVICE_ONLY_FILES):
            continue
        skipped = PREVIEW_MARKERS + DEVICE_ONLY_FUNCTIONS
        functions = [f for f in entry["functions"] if not any(marker in f["name"] for marker in skipped)]
        file_covered = sum(f["coveredLines"] for f in functions)
        file_total = sum(f["executableLines"] for f in functions)
        covered += file_covered
        total += file_total
        missed = [f for f in functions if f["coveredLines"] < f["executableLines"]]
        if missed:
            gaps.append((file_total - file_covered, entry["path"].split("/tv-box-native/", 1)[1], missed))

for uncovered, name, functions in sorted(gaps, key=lambda gap: -gap[0]):
    print(f"{uncovered:4d} uncovered  {name}")
    for function in sorted(functions, key=lambda f: f["lineNumber"]):
        missing = function["executableLines"] - function["coveredLines"]
        print(f"       {missing:3d} at line {function['lineNumber']:4d}  {function['name'][:110]}")

if total == 0:
    sys.exit("No app sources found in the coverage report")

percent = 100 * covered / total
print(f"App and design system line coverage from UI tests: {percent:.2f}% (minimum {minimum:.2f}%)")
sys.exit(0 if percent >= minimum else 1)
