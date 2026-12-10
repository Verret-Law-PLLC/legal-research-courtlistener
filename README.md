# legal-research-courtlistener

A Claude plugin that holds one skill. The skill does legal research and writes briefings. Case law comes from CourtListener and Texas statutes come from the Texas Legislature's statutes service. Every briefing must include contrary authority and a link for every source it cites.

## Layout

```
.claude-plugin/plugin.json                 plugin manifest (name, description)
skills/legal-research-courtlistener/SKILL.md   the skill itself
scripts/package.sh                          validates and builds the upload zip
```

The skill's `name` and `description` appear in two places: the frontmatter of `SKILL.md` and `plugin.json`. Keep them identical. `scripts/package.sh` refuses to build if they differ.

## Making a change

1. Edit `skills/legal-research-courtlistener/SKILL.md` (and `plugin.json` if the description changes).
2. Run `./scripts/package.sh` to validate and build `dist/legal-research-courtlistener.zip`.
3. Upload the zip to claude.ai (Settings → Capabilities/Skills → your uploaded plugin) to replace the installed version.
4. Commit the change here, so this repo stays the source of truth.

## Things the skill depends on

- **CourtListener MCP connector** with the account rate limits written into Rule 0 (10/min, 75/hour, 300/day). Update Rule 0 when those limits change.
- **Network access** to `tcss.legis.texas.gov` (statutes) and `search.txcourts.gov` (party briefs, when `briefs` is on).
- `curl`, `pdftotext`, and BeautifulSoup in the workspace for Step 4B.
