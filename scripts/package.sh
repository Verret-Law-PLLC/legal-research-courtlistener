#!/usr/bin/env bash
# Build dist/legal-research-courtlistener.zip for upload to claude.ai.
# Checks that SKILL.md frontmatter and plugin.json agree before packaging.
set -euo pipefail
cd "$(dirname "$0")/.."

NAME=legal-research-courtlistener
SKILL=skills/$NAME/SKILL.md

python3 - "$SKILL" <<'PY'
import json, re, sys
skill = open(sys.argv[1], encoding="utf-8").read()
m = re.match(r'^---\n(.*?)\n---\n', skill, re.S)
if not m:
    sys.exit("SKILL.md: missing YAML frontmatter")
fm = dict(re.findall(r'^(\w+):\s*"?(.*?)"?\s*$', m.group(1), re.M))
manifest = json.load(open(".claude-plugin/plugin.json", encoding="utf-8"))
errors = []
if fm.get("name") != manifest.get("name"):
    errors.append(f"name mismatch: SKILL.md={fm.get('name')!r} plugin.json={manifest.get('name')!r}")
if fm.get("description") != manifest.get("description"):
    errors.append("description differs between SKILL.md and plugin.json")
if len(fm.get("description", "")) > 1024:
    errors.append("description is over 1024 characters")
if errors:
    sys.exit("\n".join(errors))
print("frontmatter and manifest agree")
PY

mkdir -p dist
rm -f "dist/$NAME.zip"
zip -qr "dist/$NAME.zip" .claude-plugin skills
echo "built dist/$NAME.zip"
