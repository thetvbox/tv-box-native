import json
import sys


def failures(node, test_name=""):
    """Yields (test, message) for every failure message under a test-results node."""
    name = node.get("name", "")
    if node.get("nodeType") in ("Test Case", "Test Case Run"):
        test_name = name
    if node.get("nodeType") == "Failure Message":
        yield test_name, name
    for child in node.get("children", []):
        yield from failures(child, test_name)


results = json.load(sys.stdin)
seen = set()
for root in results.get("testNodes", []):
    for test, message in failures(root):
        if (test, message) not in seen:
            seen.add((test, message))
            print(f"{test}: {message}")
