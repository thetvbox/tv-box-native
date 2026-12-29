"""A UI test run's timings: `summary`, `slowest`, `all` and `record` read its tests, `steps` and `lookups` one test's activities."""
import json
import pathlib
import sys
from collections import defaultdict

from ui_tests import everyday_tests

SLOWEST_TESTS = 3
SHOWN_TESTS = 15
STEP_DEPTH = 3


def test_cases(node, suite=""):
    """Yields (suite, test, seconds, identifier, passed) for every test case under a test-results node."""
    kind = node.get("nodeType")
    if kind == "Test Suite":
        suite = node.get("name", suite)
    if kind == "Test Case":
        yield suite, node.get("name", ""), float(node.get("durationInSeconds", 0) or 0), node.get("nodeIdentifier", ""), node.get("result") == "Passed"
        return
    for child in node.get("children", []):
        yield from test_cases(child, suite)


def load_cases(path):
    with open(path) as file:
        results = json.load(file)
    return [case for root in results.get("testNodes", []) for case in test_cases(root)]


def summary(path):
    cases = load_cases(path)
    total = sum(case[2] for case in cases)
    print(f"{len(cases)} tests, {total:.0f}s of test time")
    by_suite = defaultdict(float)
    for suite, _, seconds, *_ in cases:
        by_suite[suite] += seconds
    for suite, seconds in sorted(by_suite.items(), key=lambda item: -item[1]):
        print(f"{seconds:7.1f}s  {suite}")
    for suite, test, seconds, *_ in sorted(cases, key=lambda case: -case[2])[:SHOWN_TESTS]:
        print(f"{seconds:7.1f}s  {suite}/{test}")


def slowest(path):
    for case in sorted(load_cases(path), key=lambda case: -case[2])[:SLOWEST_TESTS]:
        print(case[3])


def record(path):
    """Saves how long each passed test took beside the tests, for ui-shard.py, keeping the ones left out and forgetting any gone."""
    times = pathlib.Path(path).with_name("ui-test-seconds.json")
    seconds = json.loads(times.read_text()) if times.is_file() else {}
    ran = defaultdict(list)
    for suite, test, duration, _, passed in load_cases(path):
        if passed:
            ran[f"{suite}/{test.removesuffix('()')}"].append(duration)
    seconds.update({test: round(sum(durations) / len(durations), 1) for test, durations in ran.items()})
    current = everyday_tests()
    seconds = {test: seconds[test] for test in current if test in seconds}
    classes = defaultdict(list)
    for test, duration in seconds.items():
        classes[test.partition("/")[0]].append(duration)
    seconds.update({name: round(sum(durations) / len(durations), 1) for name, durations in classes.items()})
    times.write_text(json.dumps(seconds, indent=2, sort_keys=True) + "\n")


def every(path):
    for case in load_cases(path):
        print(case[3])


def activities(node, depth=0):
    """Yields (depth, start, title) for every activity in a test's timeline."""
    for activity in node.get("activities", node.get("childActivities", [])):
        yield depth, float(activity.get("startTime", 0) or 0), activity.get("title", "")
        yield from activities(activity, depth + 1)


def steps(test_id):
    data = json.load(sys.stdin)
    timelines = [list(activities(run)) for run in data.get("testRuns", [data])]
    print(f"\n{test_id}")
    # The run that took longest, which is the one that failed or hung when the others passed.
    for timeline in sorted(timelines, key=lambda t: t[-1][1] - t[0][1] if t else 0)[-1:]:
        if not timeline:
            print(json.dumps(data)[:2000])
        start = timeline[0][1] if timeline else 0
        shown = [(depth, at, title) for depth, at, title in timeline if depth <= STEP_DEPTH]
        for index, (depth, at, title) in enumerate(shown):
            if index == 0 or (depth, title) != shown[index - 1][::2]:
                repeats = next((n for n, step in enumerate(shown[index:]) if step[::2] != (depth, title)), len(shown) - index)
                suffix = f" ×{repeats}" if repeats > 1 else ""
                print(f"{at - start:7.2f}s {'  ' * depth}{title}{suffix}")


def lookups(test_id):
    """Prints the seconds a test spent finding elements that weren't there yet, which XCTest retries for a second or more."""
    data = json.load(sys.stdin)
    timeline = [step for run in data.get("testRuns", [data])[:1] for step in activities(run)]
    lost, misses, index = 0.0, 0, 0
    while index < len(timeline):
        _, start, title = timeline[index]
        after = index + 1
        while after < len(timeline) and "(retry" in timeline[after][2]:
            after += 1
        if after > index + 1 and title.startswith("Find"):
            end = timeline[after][1] if after < len(timeline) else timeline[after - 1][1]
            lost += end - start
            misses += 1
        index = after
    if misses:
        print(f"{lost:7.1f}s {misses:3d} missed lookups  {test_id}")


if __name__ == "__main__":
    command, argument = sys.argv[1], sys.argv[2]
    {"summary": summary, "slowest": slowest, "record": record, "all": every, "steps": steps, "lookups": lookups}[command](argument)
