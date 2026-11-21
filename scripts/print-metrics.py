"""Prints each performance test's measurements from `xcresulttool get test-results metrics`: the metric, its average, and
every run, so launch time and scrolling hitches can be read at a glance."""
import json
import statistics
import sys


def measurements(node, test=""):
    """Yields (test, metric, unit, values) for every measurement in the metrics JSON, whatever its nesting."""
    if isinstance(node, dict):
        test = node.get("testIdentifier", test)
        if "measurements" in node and isinstance(node["measurements"], list) and "displayName" in node:
            yield test, node["displayName"], node.get("unitOfMeasurement", ""), node["measurements"]
        for value in node.values():
            yield from measurements(value, test)
    elif isinstance(node, list):
        for value in node:
            yield from measurements(value, test)


def main():
    data = json.load(sys.stdin)
    found = list(measurements(data))
    if not found:
        print(json.dumps(data)[:4000])
    for test, metric, unit, values in found:
        runs = ", ".join(f"{value:.3g}" for value in values)
        print(f"{test}  {metric}: {statistics.mean(values):.3g} {unit}  ({runs})")


if __name__ == "__main__":
    main()
