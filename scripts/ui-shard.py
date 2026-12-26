"""Prints one simulator's share of the UI tests as -only-testing arguments, balanced by how long each test last took.

`ui-shard.py 2/5` prints the second of five shares of every test. `--only FILE` shares out the classes or tests listed in the
file instead. `--system 1/3 --turn N` keeps only the tests that turn gives one system: each test runs on one system a turn,
and on every one of them over as many turns. Each `--times FILE` gives seconds per test, and per class for tests not timed yet.
"""
import argparse
import json
import pathlib
import sys

from ui_tests import TARGET, everyday_tests, test_names

TYPICAL_TEST_SECONDS = 10


def entries(only):
    """Every test, or the tests of the classes and the single tests listed in `only`, as identifiers without the target."""
    if not only:
        return everyday_tests()
    names = test_names()
    lines = (line.strip().removeprefix(f"{TARGET}/") for line in pathlib.Path(only).read_text().splitlines())
    listed = [line for line in lines if line]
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


def on_system(items, index, count, turn):
    """The tests one system gets this turn: dealt out in order of name, then all moved along a system each turn."""
    return [item for place, item in enumerate(sorted(items)) if (place + turn) % count == index - 1]


def fraction(text):
    index, count = (int(number) for number in text.split("/"))
    return index, count


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("share", type=fraction, help="INDEX/COUNT")
    parser.add_argument("--only")
    parser.add_argument("--system", type=fraction, help="INDEX/COUNT of the systems the tests are spread over")
    parser.add_argument("--turn", type=int, default=0)
    parser.add_argument("--times", action="append", default=[], help="later files win over earlier ones")
    arguments = parser.parse_args()
    times = {}
    for path in map(pathlib.Path, arguments.times):
        if path.is_file():
            times.update(json.loads(path.read_text()))
    items = [(test, weight(test, times)) for test in entries(arguments.only)]
    if arguments.system:
        items = on_system(items, *arguments.system, arguments.turn)
    for test, _ in sorted(share(items, *arguments.share)):
        print(f"-only-testing:{TARGET}/{test}")


if __name__ == "__main__":
    main()
