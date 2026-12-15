"""Checks the package's line coverage from `swift test --show-codecov-path` and lists every line no test ran.

A line counts as run when it ran at all, as llvm-cov's lcov export and the UI coverage check count it, so a `??` fallback or
a closure on a line that ran doesn't make the line count as missed, as llvm-cov's own summary does from Xcode 27.3.
Usage: check-coverage.py <codecov JSON> <minimum %>
"""
import json
import sys

PACKAGE_SOURCES = "/Packages/TVBoxKit/Sources/"
EXCLUDED_MODULES = ("/TVBoxDesignSystem/", "/TVBoxTestSupport/")
LINE, COUNT, HAS_COUNT, REGION_ENTRY, GAP = 0, 2, 3, 4, 5


def line_counts(segments):
    """Each mapped line's run count, worked out as llvm-cov's LineCoverageStats does for its lcov export."""
    counts, wrapped, index = {}, None, 0
    last = max((segment[LINE] for segment in segments), default=0)
    for line in range(1, last + 1):
        starting = []
        while index < len(segments) and segments[index][LINE] == line:
            starting.append(segments[index])
            index += 1
        entries = [segment[COUNT] for segment in starting if segment[HAS_COUNT] and segment[REGION_ENTRY] and not segment[GAP]]
        skipped = bool(starting) and not starting[0][HAS_COUNT] and starting[0][REGION_ENTRY]
        carried = wrapped is not None and wrapped[HAS_COUNT]
        if not skipped and (carried or entries):
            counts[line] = max(([wrapped[COUNT]] if wrapped is not None else []) + entries)
        if starting:
            wrapped = starting[-1]
    return counts


def main():
    report_path, minimum = sys.argv[1], float(sys.argv[2])
    files = json.load(open(report_path))["data"][0]["files"]
    covered = total = 0
    for entry in files:
        name = entry["filename"]
        if PACKAGE_SOURCES not in name or any(module in name for module in EXCLUDED_MODULES):
            continue
        counts = line_counts(entry["segments"])
        missed = sorted(line for line, count in counts.items() if count == 0)
        covered += len(counts) - len(missed)
        total += len(counts)
        if missed:
            percent = 100 * (len(counts) - len(missed)) / len(counts)
            print(f'{percent:6.2f}%  {name.split("/Sources/")[1]}  uncovered lines: {missed}')
    if total == 0:
        sys.exit("No package sources found in the coverage report")
    percent = 100 * covered / total
    print(f"Line coverage: {percent:.2f}% (minimum {minimum:.2f}%)")
    sys.exit(0 if percent >= minimum else 1)


if __name__ == "__main__":
    main()
