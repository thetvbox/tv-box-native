"""Prints one share of the UI tests as -only-testing arguments, balancing the shares by how long each class last took.

`ui-shard.py 2/5` prints the second of five shares of every test class; `ui-shard.py 2/5 1/3` splits that share in three
and prints the first part. `--only FILE` shares out the classes or tests listed in the file instead, and each `--times FILE`
gives each class's seconds per test, from scripts/ui-test-seconds.json or the last runs on this Mac, which
`print-test-timings.py record` writes; a class missing from them counts TYPICAL_TEST_SECONDS a test.
"""
import argparse
import json
import pathlib
import re

TESTS = pathlib.Path("tv-box-nativeUITests")
TARGET = "tv-box-nativeUITests"
TYPICAL_TEST_SECONDS = 10


def test_counts():
    """How many tests each UI test class holds."""
    counts = {}
    for path in sorted(TESTS.glob("*.swift")):
        source = path.read_text()
        for name in re.findall(r"^final class (\w+): XCTestCase", source, re.MULTILINE):
            counts[name] = len(re.findall(r"func test\w+\(", source))
    return counts


def entries(only):
    """The classes, or the classes and single tests listed in `only`, as test identifiers without the target."""
    if not only:
        return list(test_counts())
    lines = (line.strip() for line in pathlib.Path(only).read_text().splitlines())
    return [line.removeprefix(f"{TARGET}/") for line in lines if line]


def weight(entry, counts, times):
    """A single test weighs its class's seconds per test, and a class that times its number of tests."""
    name, _, test = entry.partition("/")
    per_test = times.get(name, TYPICAL_TEST_SECONDS)
    return per_test if test else per_test * max(counts.get(name, 1), 1)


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
    counts = test_counts()
    items = [(entry, weight(entry, counts, times)) for entry in entries(arguments.only)]
    for part in arguments.shares:
        index, count = (int(number) for number in part.split("/"))
        items = share(items, index, count)
    for entry, _ in items:
        print(f"-only-testing:{TARGET}/{entry}")


if __name__ == "__main__":
    main()
