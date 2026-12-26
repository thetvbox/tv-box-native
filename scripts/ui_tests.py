"""The UI tests in the sources, shared by the scripts that split them and time them."""
import pathlib
import re

TARGET = "tv-box-nativeUITests"
# Classes that run only when named: the screen tour (`verify.sh screens`) and the performance tests (`verify.sh perf`).
ON_DEMAND = {"ScreenTourUITests", "PerformanceUITests", "PagePerformanceUITests"}


def test_names():
    """Each UI test class's tests, in the order the source lists them."""
    names = {}
    for path in sorted(pathlib.Path(TARGET).rglob("*.swift")):
        source = path.read_text()
        classes = list(re.finditer(r"^final class (\w+): XCTestCase", source, re.MULTILINE))
        for index, match in enumerate(classes):
            end = classes[index + 1].start() if index + 1 < len(classes) else len(source)
            names[match.group(1)] = re.findall(r"func (test\w+)\(", source[match.end():end])
    return names


def everyday_tests():
    """Every test of a full run, as Class/test."""
    return [f"{name}/{test}" for name, tests in test_names().items() if name not in ON_DEMAND for test in tests]
