"""Summarizes a UI test run's timings: `summary` and `slowest` read the tests JSON, `steps` reads one test's activities."""
import json
import sys
from collections import defaultdict

SLOWEST_TESTS = 3
SHOWN_TESTS = 15


def test_cases(node, suite=""):
    """Yields (suite, test, seconds, identifier) for every test case under a test-results node."""
    kind = node.get("nodeType")
    if kind == "Test Suite":
        suite = node.get("name", suite)
    if kind == "Test Case":
        yield suite, node.get("name", ""), float(node.get("durationInSeconds", 0) or 0), node.get("nodeIdentifier", "")
        return
    for child in node.get("children", []):
        yield from test_cases(child, suite)


def load_cases(path):
    with open(path) as file:
        results = json.load(file)
    return [case for root in results.get("testNodes", []) for case in test_cases(root)]


def summary(path):
    cases = load_cases(path)
    total = sum(seconds for _, _, seconds, _ in cases)
    print(f"{len(cases)} tests, {total:.0f}s of test time")
    by_suite = defaultdict(float)
    for suite, _, seconds, _ in cases:
        by_suite[suite] += seconds
    for suite, seconds in sorted(by_suite.items(), key=lambda item: -item[1]):
        print(f"{seconds:7.1f}s  {suite}")
    for suite, test, seconds, _ in sorted(cases, key=lambda case: -case[2])[:SHOWN_TESTS]:
        print(f"{seconds:7.1f}s  {suite}/{test}")


def slowest(path):
    for _, _, _, identifier in sorted(load_cases(path), key=lambda case: -case[2])[:SLOWEST_TESTS]:
        print(identifier)


def activities(node, depth=0):
    """Yields (depth, start, title) for every activity in a test's timeline."""
    for activity in node.get("activities", node.get("childActivities", [])):
        yield depth, float(activity.get("startTime", 0) or 0), activity.get("title", "")
        yield from activities(activity, depth + 1)


def steps(test_id):
    data = json.load(sys.stdin)
    runs = data.get("testRuns", [data])
    print(f"\n{test_id}")
    for run in runs[:1]:
        timeline = list(activities(run))
        if not timeline:
            print(json.dumps(run)[:2000])
        start = timeline[0][1] if timeline else 0
        shown = [(depth, at, title) for depth, at, title in timeline if depth <= 1]
        for index, (depth, at, title) in enumerate(shown):
            if index == 0 or (depth, title) != shown[index - 1][::2]:
                repeats = next((n for n, step in enumerate(shown[index:]) if step[::2] != (depth, title)), len(shown) - index)
                suffix = f" ×{repeats}" if repeats > 1 else ""
                print(f"{at - start:7.2f}s {'  ' * depth}{title}{suffix}")


if __name__ == "__main__":
    command, argument = sys.argv[1], sys.argv[2]
    {"summary": summary, "slowest": slowest, "steps": steps}[command](argument)
