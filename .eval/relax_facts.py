"""Print the errors and warnings each DIAGNOSTIC_TEST directive of the given test files gives,
as one FACT line per directive, for the relaxed fixer score.

The strict reference check needs the maintainers' exact diagnostic codes and wording, which a fix
written without their pull request cannot know. The relaxed score instead compares where the
diagnostics fall and how severe they are: the FACT lines of a trial's build are compared with the
FACT lines of the maintainers' fix (the task's fixed control) by the scorer, outside CI. Notes and
secondary spans are left out; codes, text and columns are not recorded.

usage: relax_facts.py SLANGC TEST_FILE...
FACT line: FACT<TAB>{"file": ..., "k": <directive index>, "exhaustive": bool,
                     "diags": [[<file name>, <line>, "error"|"warning"], ...]}
"""
from __future__ import annotations

import json
import os
import re
import subprocess
import sys

DIRECTIVE = re.compile(r"^//DIAGNOSTIC_TEST(?:\([^)]*\))?:SIMPLE\(([^)]*)\):(.*)$")
PRIMARY = {"error": "error", "fatal error": "error", "warning": "warning"}


def primary_diagnostics(output: str) -> list[list]:
    """The [file name, line, severity] of each error or warning row of slangc's machine-readable
    output (E<code> TAB severity TAB file TAB line TAB col TAB line TAB col TAB message), sorted."""
    rows = []
    for ln in output.splitlines():
        p = ln.split("\t")
        if len(p) >= 8 and p[0].startswith("E") and p[1] in PRIMARY and p[3].isdigit():
            rows.append([os.path.basename(p[2]), int(p[3]), PRIMARY[p[1]]])
    return sorted(rows)


def facts(slangc: str, path: str) -> list[dict]:
    out = []
    with open(path, encoding="utf-8", errors="replace") as fh:
        lines = fh.read().splitlines()
    for line in lines:
        m = DIRECTIVE.match(line.strip())
        opts = [o.strip() for o in m.group(1).split(",")] if m else []
        if not any(o.startswith("diag=") for o in opts):
            continue
        r = subprocess.run([slangc, path, "-enable-machine-readable-diagnostics", *m.group(2).split()],
                           capture_output=True, text=True, errors="replace", timeout=600)
        out.append({"file": path, "k": len(out), "exhaustive": "non-exhaustive" not in opts,
                    "diags": primary_diagnostics(r.stdout + "\n" + r.stderr)})
    return out


def main(argv: list[str]) -> int:
    slangc, files = argv[0], argv[1:]
    for path in files:
        if os.path.isfile(path):
            for fact in facts(slangc, path):
                print("FACT\t" + json.dumps(fact, sort_keys=True), flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
