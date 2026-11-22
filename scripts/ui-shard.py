"""Prints one share of the UI tests as -only-testing arguments, balancing the shares by how long each test last took.

`ui-shard.py 2/5` prints the second of five shares of every test; `ui-shard.py 2/5 1/3` splits that share in three and prints
the first part. `--only FILE` shares out the classes or tests listed in the file instead. Each test is shared out on its own,
so one long class can't hold a share back. Each `--times FILE` gives each test's seconds, and each class's seconds per test
for tests not timed yet, from scripts/ui-test-seconds.json or the last runs on this Mac, which `print-test-timings.py record`
writes; a test in neither counts TYPICAL_TEST_SECONDS.
"""
import argparse
import json
import pathlib
import re
import sys

TESTS = pathlib.Path("tv-box-nativeUITests")
TARGET = "tv-box-nativeUITests"
TYPICAL_TEST_SECONDS = 10
# Classes that run only when named: the screen tour (`verify.sh screens`) and the performance tests (`verify.sh perf`).
ON_DEMAND = {"ScreenTourUITests", "PerformanceUITests"}


def test_names():
    """Each UI test class's tests, in the order the source lists them."""
    names = {}
    for path in sorted(TESTS.glob("*.swift")):
        source = path.read_text()
        classes = list(re.finditer(r"^final class (\w+): XCTestCase", source, re.MULTILINE))
        for index, match in enumerate(classes):
            end = classes[index + 1].start() if index + 1 < len(classes) else len(source)
            names[match.group(1)] = re.findall(r"func (test\w+)\(", source[match.end():end])
    return names


def entries(only, names):
    """Every test, or the tests of the classes and the single tests listed in `only`, as identifiers without the target."""
    if only:
        lines = (line.strip().removeprefix(f"{TARGET}/") for line in pathlib.Path(only).read_text().splitlines())
        listed = [line for line in lines if line]
    else:
        listed = [name for name in names if name not in ON_DEMAND]
    unknown = [entry for entry in listed if not known(entry, names)]
    if unknown:
        sys.exit(f"No such UI test class or test: {', '.join(unknown)}")
    return [test for entry in listed for test in ([entry] if "/" in entry else [f"{entry}/{name}" for name in names[entry]])]


def known(entry, names):
    """Whether a listed class, or class/test, is in the UI test sources, so a typo fails the run instead of skipping it."""
    cls, _, test = entry.partition("/")
    return cls in names and (not test or test in names[cls])


def weight(test, times):
    """A test's own last time, or its class's seconds per test until it has one."""
    return times.get(test, times.get(test.partition("/")[0], TYPICAL_TEST_SECONDS))


def share(items, index, count):
    """Gives each item, the heaviest first, to the lightest share so far, so every share takes about as long."""
    loads = [[0.0, []] for _ in range(count)]
    for item in sorted(items, key=lambda item: (-item[1], item[0])):
        lightest = min(loads, key=lambda load: load[0])
        lightest[0] += item[1]
        lightest[1].append(item)
    return loads[index - 1][1]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("shares", nargs="+", help="INDEX/COUNT, applied one after another")
    parser.add_argument("--only")
    parser.add_argument("--times", action="append", default=[], help="later files win over earlier ones")
    arguments = parser.parse_args()
    times = {}
    for path in map(pathlib.Path, arguments.times):
        if path.is_file():
            times.update(json.loads(path.read_text()))
    items = [(test, weight(test, times)) for test in entries(arguments.only, test_names())]
    for part in arguments.shares:
        index, count = (int(number) for number in part.split("/"))
        items = share(items, index, count)
    for test, _ in sorted(items):
        print(f"-only-testing:{TARGET}/{test}")


if __name__ == "__main__":
    main()
