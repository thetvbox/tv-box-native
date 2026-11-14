"""Lists a UI test run's failures: `messages` prints each failure, `ids` prints the failed tests' identifiers."""
import json
import sys


def failures(node, test=("", "")):
    """Yields ((name, identifier), message) for every failure message under a test-results node."""
    if node.get("nodeType") == "Test Case":
        test = (node.get("name", ""), node.get("nodeIdentifier", ""))
    if node.get("nodeType") == "Failure Message":
        yield test, node.get("name", "")
    for child in node.get("children", []):
        yield from failures(child, test)


def unique_failures():
    results = json.load(sys.stdin)
    found = [failure for root in results.get("testNodes", []) for failure in failures(root)]
    return list(dict.fromkeys(found))


def messages():
    for (name, _), message in unique_failures():
        print(f"{name}: {message}")


def ids():
    for identifier in dict.fromkeys(identifier for (_, identifier), _ in unique_failures()):
        print(identifier)


if __name__ == "__main__":
    {"messages": messages, "ids": ids}[sys.argv[1]]()
