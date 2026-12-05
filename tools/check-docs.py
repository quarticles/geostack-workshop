#!/usr/bin/env python3
"""Check that the workbook (docs/index.html) still matches the code.

  python3 tools/check-docs.py

1. Every Block 1 query on the page (<pre data-q="Qn">) is identical to the
   same query in sql/explore.sql (full-line comments left out).
2. The `docker pull` list on the page names exactly the images in
   docker-compose.yml.

Exit 0 when everything matches, 1 with a list of differences otherwise.
"""
import html
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
page = (ROOT / "docs/index.html").read_text(encoding="utf-8")
explore = (ROOT / "sql/explore.sql").read_text(encoding="utf-8")
compose = (ROOT / "docker-compose.yml").read_text(encoding="utf-8")
problems = []

# 1. SQL
parts = re.split(r"-- ─+\n-- (Q\d)[^\n]*\n-- ─+\n", explore)
sql_file = {}
for name, body in zip(parts[1::2], parts[2::2]):
    lines = [l for l in body.splitlines() if not l.lstrip().startswith("--")]
    sql_file[name] = "\n".join(lines).strip()
sql_page = {
    name: html.unescape(body).strip()
    for name, body in re.findall(r'<pre data-q="(Q\d)"><code>(.*?)</code></pre>', page, re.S)
}
for name in sorted(set(sql_file) | set(sql_page)):
    if name not in sql_page:
        problems.append(f"{name}: in sql/explore.sql but not on the page")
    elif name not in sql_file:
        problems.append(f"{name}: on the page but not in sql/explore.sql")
    elif sql_file[name] != sql_page[name]:
        problems.append(f"{name}: the page differs from sql/explore.sql")

# 2. Images
images_compose = set(re.findall(r"^\s*image:\s*(\S+)", compose, re.M))
text = html.unescape(re.sub(r"<[^>]+>", "", page))
images_page = set(re.findall(r"^docker pull (\S+)", text, re.M))
expected = images_compose
for img in sorted(expected - images_page):
    problems.append(f"image {img} is used by docker-compose.yml but not pulled on the page")
for img in sorted(images_page - expected):
    problems.append(f"image {img} is pulled on the page but not used by docker-compose.yml")

if problems:
    print("Workbook out of date:")
    for p in problems:
        print("  -", p)
    sys.exit(1)
print(f"Workbook matches the code: {len(sql_page)} queries, {len(images_page)} images.")
