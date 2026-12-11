
from pathlib import Path
from collections import Counter
import re

ROOT = Path(__file__).resolve().parent.parent

SOURCE = ROOT / "database/seeds/hr_popul_oracle.sql"
TARGET = ROOT / "database/migrations/V2__populate_hr_data.sql"

EXPECTED_COUNTS = {
    "regions": 4,
    "countries": 25,
    "locations": 23,
    "jobs": 19,
    "departments": 27,
    "employees": 107,
    "job_history": 10,
}

sql = SOURCE.read_text(encoding="utf-8")

# Convert Oracle comments, preserving copyright and license.
sql = re.sub(
    r"(?im)^[ \t]*REM\b",
    "--",
    sql
)

# Convert SQL*Plus prompts into comments.
sql = re.sub(
    r"(?im)^[ \t]*PROMPT\b",
    "--",
    sql
)

# Remove SQL*Plus SET commands.
sql = re.sub(
    r"(?im)^[ \t]*SET[ \t]+VERIFY[ \t]+OFF[ \t]*$",
    "",
    sql
)

# Remove Oracle session configuration.
sql = re.sub(
    r"(?im)^[ \t]*ALTER SESSION\b[^;]*;",
    "",
    sql
)

# Remove Oracle constraint enable/disable statements.
sql = re.sub(
    r"(?im)^[ \t]*ALTER TABLE\s+departments\s+"
    r"(?:ENABLE|DISABLE)\s+CONSTRAINT\s+dept_mgr_fk\s*;",
    "",
    sql
)

# Remove explicit COMMIT.
# Transaction management is handled by psql or Flyway.
sql = re.sub(
    r"(?im)^[ \t]*COMMIT\s*;",
    "",
    sql
)

# PostgreSQL-specific migration instructions.
header = """-- V2: Populate HR sample data
-- Adapted from the original Oracle HR sample schema.

SET search_path TO hr;

ALTER TABLE departments
    ALTER CONSTRAINT department_manager_fk
    DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE employees
    ALTER CONSTRAINT employee_manager_fk
    DEFERRABLE INITIALLY IMMEDIATE;

SET CONSTRAINTS ALL DEFERRED;

"""

footer = """

-- Validate all deferred constraints.
SET CONSTRAINTS ALL IMMEDIATE;

-- Restore original constraint behaviour.
ALTER TABLE departments
    ALTER CONSTRAINT department_manager_fk
    NOT DEFERRABLE;

ALTER TABLE employees
    ALTER CONSTRAINT employee_manager_fk
    NOT DEFERRABLE;
"""

# Validate INSERT counts before generating the migration.
counts = Counter(
    name.lower()
    for name in re.findall(
        r"(?im)^[ \t]*INSERT INTO\s+(\w+)",
        sql
    )
)

if counts != EXPECTED_COUNTS:
    raise ValueError(
        f"Unexpected INSERT counts: {dict(counts)}"
    )

# Generate PostgreSQL migration.
TARGET.parent.mkdir(parents=True, exist_ok=True)

TARGET.write_text(
    header + sql + footer,
    encoding="utf-8"
)

print("Conversion completed successfully.")
print(f"Source: {SOURCE}")
print(f"Target: {TARGET}")

print("\nRecords by table:")

for table, count in counts.items():
    print(f"{table:15} {count:5}")

print(f"\nTotal records: {sum(counts.values())}")
