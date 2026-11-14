"""Prints the UI test classes for one CI shard, as -only-testing arguments, balancing shards by how many tests each class has."""
import pathlib
import re
import sys

TESTS = pathlib.Path("tv-box-nativeUITests")
TARGET = "tv-box-nativeUITests"


def classes():
    """Every UI test class with how many tests it holds, biggest first."""
    found = []
    for path in sorted(TESTS.glob("*.swift")):
        source = path.read_text()
        for name in re.findall(r"^final class (\w+): XCTestCase", source, re.MULTILINE):
            found.append((len(re.findall(r"func test\w+\(", source)), name))
    return sorted(found, reverse=True)


def shard(index, count):
    """Gives each class to the emptiest shard so far, so every shard ends up with about the same number of tests."""
    loads = [[0, []] for _ in range(count)]
    for tests, name in classes():
        emptiest = min(loads, key=lambda load: load[0])
        emptiest[0] += tests
        emptiest[1].append(name)
    return loads[index - 1][1]


if __name__ == "__main__":
    index, count = (int(part) for part in sys.argv[1].split("/"))
    print("\n".join(f"-only-testing:{TARGET}/{name}" for name in shard(index, count)))
