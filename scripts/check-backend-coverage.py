"""Reads the Edge Functions' lcov report from stdin and fails below the minimum line coverage."""
import sys

FUNCTION_SOURCES = "/supabase/functions/"
TEST_SOURCES = "/supabase/functions/tests/"

minimum = float(sys.argv[1])
covered = total = 0
name, missed = "", []
for line in sys.stdin:
    kind, _, value = line.strip().partition(":")
    if kind == "SF":
        name, missed = value, []
    elif kind == "DA" and FUNCTION_SOURCES in name and TEST_SOURCES not in name:
        number, hits = value.split(",")[:2]
        total += 1
        covered += int(hits) > 0
        if int(hits) == 0:
            missed.append(int(number))
    elif kind == "end_of_record" and missed:
        print(f"{len(missed):4d} uncovered  {name.split(FUNCTION_SOURCES)[1]}  lines {missed}")

if total == 0:
    sys.exit("No Edge Function sources found in the coverage report")

percent = 100 * covered / total
print(f"Edge Function line coverage: {percent:.2f}% (minimum {minimum:.2f}%)")
sys.exit(0 if percent >= minimum else 1)
