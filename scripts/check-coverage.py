import json
import sys

PACKAGE_SOURCES = "/Packages/TVBoxKit/Sources/"
EXCLUDED_MODULES = ("/TVBoxDesignSystem/", "/TVBoxTestSupport/")

report_path, minimum = sys.argv[1], float(sys.argv[2])
files = json.load(open(report_path))["data"][0]["files"]

covered = total = 0
for entry in files:
    name = entry["filename"]
    if PACKAGE_SOURCES not in name or any(module in name for module in EXCLUDED_MODULES):
        continue
    lines = entry["summary"]["lines"]
    covered += lines["covered"]
    total += lines["count"]
    if lines["percent"] < 100:
        missed = sorted({seg[0] for seg in entry["segments"] if seg[3] and seg[2] == 0 and not seg[5]})
        print(f'{lines["percent"]:6.2f}%  {name.split("/Sources/")[1]}  uncovered lines: {missed}')

if total == 0:
    sys.exit("No package sources found in the coverage report")

percent = 100 * covered / total
print(f"Line coverage: {percent:.2f}% (minimum {minimum:.2f}%)")
sys.exit(0 if percent >= minimum else 1)
