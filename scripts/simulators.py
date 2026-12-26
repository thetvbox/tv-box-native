"""Boots the simulators a run needs and prints their identifiers, one per line.

`pool <main simulator> <how many>` keeps clones of a simulator booted between runs, as a fresh one spends minutes settling.
`tour <small|medium|large|ipad|duo> <how many>` makes "TV Box Tour <Size> n" on the newest iOS that runs one that size.
`shutdown` stops the tour's simulators, and `shutdown-all` every one, as a dozen at once exhaust the Mac's process limit.
"""
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

APP = "com.thetvbox.ios"
FOLDABLE_WORDS = ("Duo", "Fold", "Flip")
# The 6.3-inch class App Store Connect calls the medium display, such as the iPhone 18 Pro.
MEDIUM_RANK = 2


def simctl(*arguments, check=True):
    return subprocess.run(["xcrun", "simctl", *arguments], check=check, capture_output=True, text=True).stdout


def ready(identifier):
    """Boots a simulator that's down, turns Increased Contrast off, and removes the app, so the run installs it fresh."""
    simctl("boot", identifier, check=False)
    simctl("bootstatus", identifier, "-b")
    simctl("ui", identifier, "increase_contrast", "disabled", check=False)
    simctl("uninstall", identifier, APP, check=False)


def ready_all(identifiers):
    with ThreadPoolExecutor(max(len(identifiers), 1)) as executor:
        list(executor.map(ready, identifiers))
    return identifiers


def runtime_version(runtime):
    """iOS-27-0 sorts after iOS-26-4, so the newest runtime wins as with OS=latest."""
    return tuple(int(part) for part in runtime.rsplit(".", 1)[-1].split("-")[1:] if part.isdigit())


def available_devices():
    listing = json.loads(simctl("list", "devices", "--json"))["devices"]
    return [(runtime, device) for runtime, devices in listing.items() for device in devices if device.get("isAvailable", True)]


def pool(main_name, count):
    devices = available_devices()
    runtime, main = max(
        ((runtime, device) for runtime, device in devices if device["name"] == main_name), key=lambda found: runtime_version(found[0])
    )
    prefix = f"{main_name} UI "
    pooled = {device["name"].removeprefix(prefix): device for found, device in devices if found == runtime and device["name"].startswith(prefix)}
    identifiers = []
    for number in range(1, count + 1):
        if str(number) in pooled:
            identifiers.append(pooled[str(number)]["udid"])
        else:
            # Cloning needs the main simulator shut down; the clone carries its settings, as Xcode's own clones do.
            simctl("shutdown", main["udid"], check=False)
            identifiers.append(simctl("clone", main["udid"], f"{prefix}{number}").strip())
    return ready_all(identifiers)


def phones(runtime):
    """The iPhones a runtime runs, leaving out foldables, which open to a wide screen with a sidebar instead of a tab bar."""
    return [
        kind for kind in runtime["supportedDeviceTypes"]
        if kind.get("productFamily") == "iPhone" and not any(word in kind["name"] for word in FOLDABLE_WORDS)
    ]


def foldables(runtime):
    return [kind for kind in runtime["supportedDeviceTypes"] if any(word in kind["name"] for word in FOLDABLE_WORDS)]


def newest_ios_runtime(size):
    """The newest iOS that runs a regular iPhone, or for `duo`, the newest that runs a foldable one."""
    runtimes = json.loads(simctl("list", "runtimes", "--json"))["runtimes"]
    runs = foldables if size == "duo" else phones
    ios = [runtime for runtime in runtimes if runtime.get("platform") == "iOS" and runtime.get("isAvailable") and runs(runtime)]
    return max(ios, key=lambda runtime: tuple(int(part) for part in runtime["version"].split(".")))


def screen_rank(name):
    """Orders iPhones from the smallest screen to the largest by their names, since simulator profiles leave sizes out."""
    if "SE" in name or "mini" in name:
        return 0
    if name.rstrip().endswith("e"):
        return 1
    if "Max" in name or "Plus" in name or "Air" in name:
        return 4 if "Max" in name else 3
    return 2


def largest_ipad(runtime):
    """The newest 13-inch iPad Pro, the iPad size App Store Connect asks screenshots for."""
    ipads = [kind for kind in runtime["supportedDeviceTypes"] if kind.get("productFamily") == "iPad" and "13-inch" in kind["name"]]
    return sorted(ipads, key=lambda kind: ("Pro" in kind["name"], kind["name"]))[-1]


def device_type(runtime, size):
    """The newest model of the smallest, a medium (the newest Pro), or the largest iPhone; TOUR_SMALL and the like can name one."""
    if size == "ipad":
        return largest_ipad(runtime)
    if size == "duo":
        return foldables(runtime)[-1]
    iphones = phones(runtime)
    chosen = os.environ.get(f"TOUR_{size.upper()}")
    if chosen:
        return next(kind for kind in iphones if kind["name"] == chosen)
    if size == "medium":
        regular = [kind for kind in iphones if screen_rank(kind["name"]) == MEDIUM_RANK]
        return sorted(regular, key=lambda kind: ("Pro" in kind["name"], kind["name"]))[-1]
    ranked = sorted(iphones, key=lambda kind: (screen_rank(kind["name"]), kind["name"]))
    return ranked[0] if size == "small" else ranked[-1]


def tour_simulators(size, count):
    runtime = newest_ios_runtime(size)
    kind = device_type(runtime, size)
    print(f"Touring on {kind['name']} with iOS {runtime['version']}", file=sys.stderr)
    devices = json.loads(simctl("list", "devices", "--json"))["devices"].get(runtime["identifier"], [])
    existing = {device["name"]: device["udid"] for device in devices if device.get("isAvailable", True)}
    names = [f"TV Box Tour {size.title()} {number}" for number in range(1, count + 1)]
    return ready_all([
        existing.get(name) or simctl("create", name, kind["identifier"], runtime["identifier"]).strip() for name in names
    ])


def shutdown():
    """Shuts the tour's simulators down, leaving the Mac's memory to the UI test pool."""
    listing = json.loads(simctl("list", "devices", "--json"))["devices"]
    for device in (device for devices in listing.values() for device in devices):
        if device["name"].startswith("TV Box Tour ") and device.get("state") == "Booted":
            simctl("shutdown", device["udid"], check=False)


if __name__ == "__main__":
    command, *arguments = sys.argv[1:] or [""]
    if command == "pool":
        print("\n".join(pool(arguments[0], int(arguments[1]))))
    elif command == "tour":
        print("\n".join(tour_simulators(arguments[0], int(arguments[1]))))
    elif command == "shutdown":
        shutdown()
    elif command == "shutdown-all":
        simctl("shutdown", "all", check=False)
    else:
        sys.exit(__doc__)
