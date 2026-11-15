"""Keeps a pool of clones of the main simulator booted for UI tests, and prints their identifiers, one per line.

A run reuses the pool rather than cloning and booting fresh simulators as Xcode's parallel testing does: a freshly booted
simulator spends minutes on background work that slows every test. Each run starts from a fresh install of the app.
Usage: simulator-pool.py <main simulator name> <how many>
"""
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

APP = "com.thetvbox.ios"


def simctl(*arguments, check=True):
    return subprocess.run(["xcrun", "simctl", *arguments], check=check, capture_output=True, text=True).stdout


def runtime_version(runtime):
    """iOS-27-0 sorts after iOS-26-4, so the newest runtime wins as with OS=latest."""
    return tuple(int(part) for part in runtime.rsplit(".", 1)[-1].split("-")[1:] if part.isdigit())


def available_devices():
    listing = json.loads(simctl("list", "devices", "--json"))["devices"]
    return [(runtime, device) for runtime, devices in listing.items() for device in devices if device.get("isAvailable", True)]


def ready(identifier):
    """Boots a pool simulator that's down and removes the app, so the run installs it fresh."""
    simctl("boot", identifier, check=False)
    simctl("bootstatus", identifier, "-b")
    simctl("uninstall", identifier, APP, check=False)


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
    # Pool simulators past the count, left from a run with more of them, only take up memory.
    for name, device in pooled.items():
        if not (name.isdigit() and int(name) <= count) and device["state"] == "Booted":
            simctl("shutdown", device["udid"], check=False)
    with ThreadPoolExecutor(count) as executor:
        list(executor.map(ready, identifiers))
    return identifiers


if __name__ == "__main__":
    print("\n".join(pool(sys.argv[1], int(sys.argv[2]))))
