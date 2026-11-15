"""Reads the Edge Functions' lcov report from stdin and fails below the minimum line or branch coverage."""
import pathlib
import sys

FUNCTION_SOURCES = "/supabase/functions/"
TEST_SOURCES = "/supabase/functions/tests/"

minimum = float(sys.argv[1])
covered = total = branches_taken = branches = 0
name, missed, untaken = "", [], []
reported = set()
for line in sys.stdin:
    kind, _, value = line.strip().partition(":")
    if kind == "SF":
        name, missed, untaken = value, [], []
        reported.add(value.split(FUNCTION_SOURCES)[-1])
    elif kind == "DA" and FUNCTION_SOURCES in name and TEST_SOURCES not in name:
        number, hits = value.split(",")[:2]
        total += 1
        covered += int(hits) > 0
        if int(hits) == 0:
            missed.append(int(number))
    elif kind == "BRDA" and FUNCTION_SOURCES in name and TEST_SOURCES not in name:
        number, _, _, taken = value.split(",")
        branches += 1
        if taken not in ("-", "0"):
            branches_taken += 1
        else:
            untaken.append(int(number))
    elif kind == "end_of_record" and (missed or untaken):
        source = name.split(FUNCTION_SOURCES)[1]
        if missed:
            print(f"{len(missed):4d} uncovered  {source}  lines {missed}")
        if untaken:
            print(f"{len(untaken):4d} branches never taken  {source}  at lines {sorted(set(untaken))}")

if total == 0:
    sys.exit("No Edge Function sources found in the coverage report")

# A function no test loads is missing from the report entirely, so it would not count against the coverage.
sources = pathlib.Path("supabase/functions")
every_source = {str(path.relative_to(sources)) for path in sources.rglob("*.ts") if "tests" not in path.parts}
unloaded = sorted(every_source - reported)
if unloaded:
    sys.exit(f"No test loads these Edge Function sources: {', '.join(unloaded)}")

percent = 100 * covered / total
branch_percent = 100 * branches_taken / branches if branches else 100
print(f"Edge Function line coverage: {percent:.2f}%, branch coverage: {branch_percent:.2f}% (minimum {minimum:.2f}%)")
sys.exit(0 if percent >= minimum and branch_percent >= minimum else 1)
