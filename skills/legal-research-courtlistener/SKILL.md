---
name: "legal-research-courtlistener"
description: "Legal research and briefing sourced from CourtListener (case law) and the Texas Legislature's statutes site (Texas codes and Constitution). Use for case-law and Texas statutory research, memos, or briefs that need supporting and contrary authority with a link for every cited source."
---

# Legal Research — CourtListener + Texas Statutes

Research a legal question and produce a briefing in which every case authority comes from the CourtListener MCP, every Texas statutory or constitutional provision comes from the Texas Legislature's online statutes service (statutes.capitol.texas.gov), both sides of the question are argued, and every cited source is linked.

## Parameters

Read these from the invocation arguments (`key=value` after the skill name) or from plain language in the request ("criminal only", "go deep", "read the briefs"). If a parameter isn't given, use its default and don't ask. State the parameters in effect in one line before starting.

| Parameter | Values | Default |
|---|---|---|
| `scope` | `all`, `criminal`, `family`, `civil`, `federal` | `all` |
| `depth` | `quick`, `standard`, `deep` | `standard` |
| `rounds` | max research rounds in `deep` mode (1–10) | `5` |
| `budget` | max CourtListener requests for this run | quick `10`, standard `35`, deep `60` |
| `courts` | comma-separated CourtListener court IDs; overrides the scope's court list | per scope |
| `since` | `yyyy-mm-dd`; passed as `filed_after` on every search | none |
| `briefs` | `off`, `on`, or a number: how many lead Texas court of appeals cases to pull party briefs for (Step 4B) | `off` (`on` = 3 cases) |
| `resume` | continue a run from an existing `research-notes.md` | off |

**Scope limits.** Apply the scope to both statutes (Step 2A) and cases (Steps 2–4):
- `criminal`: statutes from PE and CR only, plus HS, TN, or another code only when the charged offense is defined there (e.g., HS ch. 481, TN ch. 550). Courts: `texcrimapp`, `texapp` limited to criminal appeals (add `caseName:"v. State"` or `caseName:"State v."` to keyword searches; drop any civil case that slips through), and `ca5`/`scotus` limited to criminal matters (`caseName:"United States v."` or a habeas posture). Exclude civil, family, and juvenile-civil cases unless the user asks for them.
- `family`: statutes from FA (plus CP or ES when the question needs them); courts `tex`, `texapp`.
- `civil`: statutes from CP, BC, PR, IN, LA, GV, and other civil codes as relevant; courts `tex`, `texapp`, `ca5`.
- `federal`: courts `scotus`, `ca5`, and the Texas federal district courts; skip Step 2A unless a Texas statute is at issue.
- `all`: no limit beyond Step 1's framing.
If the scope would exclude authority that plainly controls (for example, a civil case construing the same constitutional provision), don't cite it, but name it as a lead in Research Limits.

**Depth.**
- `quick`: one keyword search and one semantic search per issue, plus one contrary pass. Read only what's cited. A short answer with Governing Law, the key authority on each side, and Research Limits.
- `standard`: the full workflow below, as written.
- `deep`: the full workflow plus the iterative loop in Step 4A.

## Rule 0: Respect CourtListener rate limits

Kyle's account is limited to **10 requests/minute, 75/hour, and 300/day** across nearly every CourtListener tool (search, get_more_results, read_document, search_document, call_endpoint, get_endpoint_item, get_counts). `analyze_citations` and `resume_citation_analysis` use a separate quota of 60 citations/minute. `get_api_usage` never spends the main quota. Treat the live numbers from `get_api_usage` as authoritative if they differ from these.

**Before starting:** call `get_api_usage` and report the `user` scope's remaining hourly and daily requests in one line. Compare them with the run's `budget`:
- If the remaining hourly or daily requests can't cover the budget, tell the user. Either shrink the run (lower the depth, fewer issues, a narrower scope) or ask whether to start now and continue after the reset time.
- If the user's quota is exhausted (`blocked: true`), say when it resets (convert `reset_at` to the user's local time) and stop.

**While running:**
- Keep a running count of requests spent. Stay within the budget; finishing under budget is fine.
- Pace to at most 8 requests per minute, and no more than 3 CourtListener calls in parallel.
- Always pass `fields` to request only what's needed. Never request full-text fields from endpoints.
- Never repeat a search. Check the searches already run (the research log in deep mode) before each query.
- Use `get_more_results` only when the first page is mostly relevant hits.
- Before reading a whole long opinion, use `search_document` to find the passage, and read only the chunks around it. Read in full only opinions likely to be cited.
- Prefer one well-built query (with AND/OR and a court filter) over several narrow ones.
- Before `analyze_citations`, gather all citations into one draft so it runs once.

**On a 429 or rate-limit error:** don't retry right away. Call `get_api_usage` and read `reset_at` for the limit that's blocked.
- If the reset is under about 2 minutes away, wait it out (for example, `sleep` in the shell), then continue.
- If it's longer, save progress (in deep mode, update `research-notes.md` with the open leads and the next planned searches), tell the user the reset time in their local time, and stop with a note that they can continue with `resume`. Never loop on retries.

## Rule 1: Two approved sources, nothing else

- **Case law** — every case, holding, quotation from an opinion, and procedural fact must come from a document retrieved through the CourtListener MCP tools (`mcp__CourtListener__*`) in this session.
- **Texas statutes and the Texas Constitution** — every provision cited or quoted must come from the Texas Legislature's statutes service in this session: the public site `statutes.capitol.texas.gov` and its backing hosts `tcss.legis.texas.gov/api/` and `tcss.legis.texas.gov/resources/` (see Step 2A).
- **Party briefs (only when `briefs` is on)**: briefs filed in Texas courts of appeals, retrieved from the Texas Judicial Branch case search at `search.txcourts.gov` in this session (see Step 4B). Briefs are evidence of what the parties argued, never authority. Don't cite a brief for a proposition of law. A case or statute cited in a brief is only a lead: retrieve and read it from the approved sources above before it goes in the briefing.

- Do not use web search, other websites, uploaded files, other connectors, or past conversations as a source of law. WebFetch, browser tools, and shell requests may be used only against the Texas statutes hosts above and, when `briefs` is on, `search.txcourts.gov`.
- Do not cite, quote, or characterize any case from training knowledge. Recalling a case name is only a lead: find it in CourtListener and read it there before it goes in the briefing. If it cannot be found there, it stays out.
- Do not state a holding from a search snippet or headnote alone. Read the relevant part of the opinion first.
- If the CourtListener tools are unavailable or erroring, stop and tell the user. Do not fall back to another source.
- If the Texas statutes service is unreachable, say so, cite statutory text only as quoted inside a CourtListener opinion (flagged as such), and list the gap in Research Limits.
- Never supply statutory or rule text from memory.
- The user's own facts and stated procedural posture are inputs, not sources; use them, and label them as the user's facts.

### What CourtListener does not have

CourtListener holds opinions, dockets, RECAP filings, oral arguments, and judge data. It is not a code service and not a citator. So:

- Texas statutes and constitutional text: retrieve them from the Texas statutes service (Step 2A). Statutory text quoted inside an opinion is a lead, not the source — it may be a superseded version.
- Rules of procedure and evidence (Tex. R. Evid., Tex. R. App. P., Tex. R. Civ. P., local rules) and federal statutes and rules are not on the Texas statutes site: quote them only as they appear inside a CourtListener opinion, cite and link that opinion as the source of the quotation, and say the text should be checked against the current rule.
- Subsequent history and treatment: CourtListener has no KeyCite/Shepard's equivalent. Check treatment as described in Step 4, and say in the briefing that good-law status was checked only within CourtListener.
- Secondary sources (treatises, law reviews, practice guides) are out of scope. Do not cite them.

When a gap matters to the answer, name it in the Research Limits section rather than filling it.

## Workflow

### Step 1: Frame the question

Identify the jurisdiction, court level, issue(s), the user's side if any, the procedural posture, and any date that controls which version of a statute applies (offense date, filing date, accrual date). If jurisdiction is not stated and cannot be inferred from the request, ask once. Kyle's default practice jurisdiction is Texas state courts and the Fifth Circuit; confirm rather than assume when a request is ambiguous.

### Step 2: Search for supporting authority

Use `mcp__CourtListener__search` (type `o` for opinions). Apply the `scope` court list (or `courts`) and `since` to every search in Steps 2–4A, and follow Rule 0 on every call. When `briefs` is on, include `docketNumber` in the search `fields` so Step 4B can find each case without extra requests.

- Run both a keyword search (Lucene syntax: quoted phrases, AND/OR/NOT, `caseName:`) and a `semantic=true` natural-language search for each issue. They surface different cases.
- Filter by `court`. State intermediate appellate courts use one statewide ID (`texapp`, never a district number). Common IDs: `scotus`, `ca5`, `tex`, `texcrimapp`, `texapp`. Use `mcp__CourtListener__get_choices` with `field_name="court"` for others.
- Use `order_by="citeCount desc"` to find leading cases and `order_by="dateFiled desc"` to find the current state of the law. Run both.
- Use `filed_after` to check for recent developments. Use `mcp__CourtListener__get_more_results` to page when the first page is not enough.
- Prefer binding authority, then persuasive authority. Note published vs. unpublished status.

### Step 2A: Pull the controlling Texas statutes

Run this whenever the question turns on a Texas statute or constitutional provision — elements of an offense, punishment ranges, enhancements, CCP procedure, Family Code, limitations, and the like. Identify the provisions from the question and from the lead opinions found in Step 2.

Pull only codes inside the `scope` (see Parameters); when `scope=criminal`, run full-text searches against PE and CR, not `ZZ`. The Texas statutes service is not CourtListener, so its calls don't count against the CourtListener budget.

**Endpoints.** The public site is a JavaScript app that returns an empty shell to non-browser fetches, so go to the backing service directly. No key needed; JSON unless noted.

| Purpose | URL |
|---|---|
| Locate a section | `https://tcss.legis.texas.gov/api/GetStatuteArray/GetStatuteArray/{CODE}/null/{SECTION}/null/null/null/null/null/null/null/null` → `[{name, hid, ahid, url}]`. `url` is the chapter page with a `#section` anchor. |
| Current chapter text | `https://tcss.legis.texas.gov/resources/{CODE}/htm/{CODE}.{CHAPTER}.htm` (also `/pdf/….pdf`, `/word/….docx`) |
| Full-text search | `https://tcss.legis.texas.gov/api/TCASSearch/GetPage/{page}/{CODE or ZZ}/{url-encoded terms}` → `[{ResultNumber, Title, DocViewer, DocumentCode}]`. Quoted phrases and AND work. Hits are chapter-level; open the chapter and find the sections. |
| Version on a past date (2004-01-01 onward) | `api/StatutesByDate/GetCodes/{yyyy-mm-dd}` → `codeID`; `api/StatutesByDate/GetChapters/{codeID}/CH/{date}` (`AR` for CN) → chapter `value` as `hid.ahid`; `api/StatutesByDate/GetArtSecList/{codeID}/{CODE}/{SE or AS}/{chapter hid}/{date}` (`AS` for CR, PB, WL) → section `value` as `hid.ahid`; `api/StatutesByDate/GetStatuteBody/{hid}/{ahid}/{date}` → `{statuteBody, hadText}` |

Code abbreviations: PE Penal; CR Code of Criminal Procedure; FA Family; CP Civil Practice & Remedies; ES Estates; GV Government; HS Health & Safety; TN Transportation; OC Occupations; LG Local Government; PR Property; IN Insurance; BC Business & Commerce; ED Education; EL Election; LA Labor; TX Tax; CN Texas Constitution; CV Vernon's Civil Statutes; ZZ all codes (search only). Pull `GetCodes` for the rest. CCP uses articles: `CR` + `38.23` resolves to `CR.38.htm#38.23`.

**Retrieving the text**
- Verbatim text needs a tool that returns the page as-is: shell `curl` if the workspace can reach `tcss.legis.texas.gov`; otherwise a browser page-text read (built-in browser or Chrome `get_page_text`) on the resource URL.
- WebFetch returns a model summary, not the page. Use it only to locate sections, IDs, and search hits. Never quote statutory text from a WebFetch result.
- If verbatim text cannot be retrieved, cite and link the section, describe it, mark it "text not verified," and list it in Research Limits.

**Check on every provision**
- Read the whole section, not just the subsection: definitions (e.g., Penal Code § 1.07 and chapter definitions), exceptions, defenses, and the punishment-grade subsections.
- Read the history note under the section (original Act, then the "Amended by:" lines with bill numbers and effective dates). Report the most recent amendment.
- Multiple versions: if `GetStatuteArray` returns more than one entry, or the text carries "Text of section effective until…" or "Text of subsection as amended by…" headings, report each version and which one applies.
- Controlling date: criminal matters are governed by the law in effect on the offense date. When the date is known and an amendment falls after it, pull the version in effect on that date with the StatutesByDate chain. The by-date body may carry several date-tagged versions; pick the one whose effective range covers the date and say which. Versions before 2004 are not available — flag it.
- Compare statutory text quoted in the lead opinions with the version that governs the user's facts. If an opinion construed an older version, say so; it affects the weight of the case.
- Find the cases construing each provision: search CourtListener on the citation (e.g., `"22.01" AND "Penal Code"`, `"art. 38.23"`) and fold the results into Steps 2 and 3.

### Step 3: Search for contrary authority — mandatory

This is a separate search pass, not a by-product of Step 2. Run searches designed to find the other side:

- Rephrase the query from the opponent's position (the opposite outcome, the exception, the limiting doctrine).
- Search for cases that distinguish, limit, criticize, or decline to follow the main supporting cases: query the lead case name together with terms such as `distinguish`, `declined to follow`, `overruled`, `abrogated`, `disapproved`, `limited`.
- Read dissents and concurrences in the lead cases. `read_document` with a `cluster_id` lists every opinion in the cluster in `cluster_opinions`; read separate opinions by `opinion_id`.
- Look for splits among courts of appeals or between sister courts.
- Look for cases with similar facts that came out the other way.

If a genuine search finds no contrary authority, say so in the briefing and list the searches run. Never omit the contrary section, and never invent a weak opposing case to fill it.

### Step 4: Read and verify

- Read every opinion that will be cited with `mcp__CourtListener__read_document` (use `chunk_index` for long opinions) or locate the relevant passage with `mcp__CourtListener__search_document`, then read around it.
- Confirm each proposition is actually in the opinion and is holding rather than dicta; label dicta as dicta.
- Record the pinpoint page where the opinion's text shows it.
- Check later treatment: search for later opinions citing the case (the `opinions-cited` endpoint via `mcp__CourtListener__call_endpoint`, or a search on the case name with `filed_after` set to its decision date) and scan for negative treatment.
- Before finalizing, run the draft's citations through `mcp__CourtListener__analyze_citations` (pass the draft text). Fix or remove any citation that fails to verify or draws a case-name mismatch warning.

### Step 4A: Iterative research loop (`depth=deep` only)

After Steps 2–4, keep researching in rounds until the issue is saturated.

**Keep a research log** at `research-notes.md` in the working directory. Update it after every round. It is working material, not a source:
- **Run state**: parameters, requests spent so far, rounds completed.
- **Authorities read**: cite, court, year, holding (or dicta), side favored, pinpoint, CourtListener URL.
- **Findings and patterns**: recurring rules and tests; the facts courts treat as decisive; how outcomes split by court, time period, or fact pattern; splits; trends after an amendment.
- **Open leads**: cited cases not yet read, later citing cases not yet checked, statutory terms, doctrines, and fact variations not yet searched, and opposing-side angles.
- **Searches run**: each query, its filters, and how many new relevant results it returned.

With `resume`, read the existing `research-notes.md` first, and pick up from its open leads and run state instead of repeating Steps 2–4.

**Each round:**
1. Call `get_api_usage`. If the remaining budget or hourly quota can't cover a round (about 8–12 requests), stop under the budget rule below.
2. Choose the 3–6 most promising open leads, favoring binding courts, recent decisions, and contrary angles.
3. Turn them into searches. Follow citations both ways: the cases the lead opinions cite (`opinions-cited` via `call_endpoint`) and later cases citing them (name search with `filed_after`). Use the decisive-fact patterns as new semantic queries, and use doctrinal terms found in the opinions as new keyword queries.
4. Read and verify new authority under Step 4's rules, then update the log.
5. Score the round: count **new relevant authorities**, meaning cases or provisions not seen before that change or confirm a proposition in the briefing. Repeat hits and off-point cases don't count.

**Stop when** any of these happens:
- **Saturation**: two rounds in a row add no new relevant authority.
- **Round cap**: `rounds` is reached.
- **Budget**: the `budget` is spent, or the hourly or daily quota can't cover another round.

If the run stops on the round cap or the budget while leads are still producing results, say so plainly, list the unexhausted leads, and give the time the quota resets so the user can continue with `resume`. Saturation means the searches stopped producing new authority, not that the issue is provably exhausted, and the briefing says it that way.

In the briefing, write the patterns from the log into a **Patterns in the Case Law** subsection under Assessment, and deliver `research-notes.md` alongside the briefing.

### Step 4B: Read the briefs (`briefs` on)

For the lead Texas court of appeals cases (up to the `briefs` count), pull and read the parties' briefs, favoring the cases most on point. In `deep` mode, also run this for strong cases found in later rounds while the count allows. Calls to `search.txcourts.gov` don't count against the CourtListener budget, but make them one at a time, at a modest pace.

**1. Find the case page.** Take the case number from CourtListener's `docketNumber` (e.g., `01-24-00940-CR`). The first two digits are the court of appeals, so the `coa` code is `coa` plus those two digits (`01` → `coa01`, through `coa15`):
`https://search.txcourts.gov/Case.aspx?cn={case number}&coa=coa{NN}`
If the docket number is missing or malformed, skip the case and note it. Don't guess a case number. For a Court of Criminal Appeals or Supreme Court of Texas case, use the court code the site itself shows for that case; never guess one.

**2. Identify each brief.** On the case page, read the **APPELLATE BRIEFS** table (HTML id `ctl00_ContentPlaceHolder1_grdBriefs`). Its columns are Date, Event Type, Description, and Document:
- **Description** names the filing party (`Appellant`, `State`, `Appellee`, `Relator`, and so on). This is how to tell the appellant's brief from the State's or appellee's, because the document URLs carry no party marker.
- **Event Type** tells the kind of filing (`Brief filed - oral argument requested`, `…not requested`, a reply brief, an amicus brief). A second appellant brief filed after the State's is the reply brief.
- **Document**: each row links two PDFs. Take the one labeled **Brief** (`DT=Brief` in the URL). Skip the one labeled **Notice** (`DT=BRIEF FLD …`), which is the clerk's filing notice.

Each Document cell holds its own nested table, so regex-based parsing misses rows. Parse with an HTML parser (BeautifulSoup; install with `pip install --break-system-packages beautifulsoup4` if missing) and read only the table's top-level rows (`find_all('tr', recursive=False)`) and their top-level cells.

Expect two or three briefs per case: appellant, State or appellee, and sometimes a reply. Use the links exactly as the page gives them, made absolute with `https://search.txcourts.gov/`. Never construct a SearchMedia URL.

**3. Get the text.**
1. Workspace shell (the normal path; `search.txcourts.gov` is allowed in Kyle's network settings): fetch the case page and the PDFs with `curl`, then extract text with `pdftotext -layout`. Save them under a per-case folder, such as `briefs/01-24-00940-CR/`, named by party (`appellant.pdf`, `state.pdf`, `reply.pdf`).
2. If the shell can't reach the site (the proxy refuses the host), tell the user that `search.txcourts.gov` needs to be allowed in Settings > Capabilities. Then list each brief with its party, date, and link, marked "not read", and name the gap in Research Limits. The built-in browser can read the case page (`get_page_text`), but its PDF viewer exposes no text, so it can't read the briefs. Don't inject outside scripts or libraries into the court's pages.
Don't use WebFetch for this site: it is refused, and it would return a summary anyway.

**4. Read for what matters.** Use the brief's table of contents to jump to the issues presented (or points of error), the summary of the argument, the argument on the issue being researched, and the preservation and standard-of-review sections. Read the whole brief only when the issue runs throughout it. Note:
- each side's framing of the issue, its strongest argument, and its key authorities;
- the arguments the court adopted, rejected, or didn't reach (compare against the opinion);
- preservation or waiver problems, and harm-analysis arguments;
- authorities cited in the briefs that aren't yet in the research. Add them as leads (to the open leads in `research-notes.md` in deep mode), and read them in CourtListener before using them.

### Step 5: Write the briefing

Use this structure unless the user asks for another:

1. **Question Presented**
2. **Short Answer** — the answer and how confident the authority makes it.
3. **Facts / Posture** — as supplied by the user.
4. **Governing Law** — the controlling statute(s) as retrieved from the Texas statutes service, with the latest amendment and effective date (and the as-of version, if a past date controls), then the controlling case-law rule.
5. **Supporting Arguments** — each argument with its authority.
6. **Contrary Arguments** — the strongest version of the other side, with its authority, written as opposing counsel would write it. Not a strawman.
7. **Response to Contrary Arguments** — how each is distinguished or answered, and where it cannot be.
8. **Assessment** — a candid view of which side is stronger and why, and the main risk. When `briefs` is on, add a **What the Parties Argued** subsection: for each case whose briefs were read, how each side framed the issue, which arguments won or lost, and any preservation lessons. Cite briefs as `Appellant's Br. at 12` or `State's Br. at 8`, linked to the brief's SearchMedia URL.
9. **Research Limits** — a note that statutory text was taken from the Texas Legislature's online statutes service, which the Legislature says is not intended to replace the official versions; the parameters used (scope, depth, and in `deep` mode the rounds run and whether the loop stopped on saturation, the round cap, or the budget); CourtListener requests spent; briefs read and briefs that couldn't be retrieved; courts and date ranges searched; statutes pulled and the version or date used; anything neither source could supply (rule text, citator treatment, pre-2004 statutory versions, unverified statutory text, unavailable opinions); and propositions that still need verification elsewhere.
10. **Table of Authorities** — every source cited, with link.

The contrary section must carry real weight. If the user's position is the weaker one, say so plainly.

## Rule 2: Every cited source is linked

- Every citation in the briefing is a link to its source page — CourtListener for cases, the Texas statutes service for statutes — at the point where it is cited and again in the Table of Authorities.
- Build the URL from the `absolute_url` field returned by the tools, prefixed with `https://www.courtlistener.com`. Never construct or guess a URL from a case name or citation.
- Format: `[Case Name, Reporter Cite (Court Year)](https://www.courtlistener.com/opinion/...)`. Example shape only: `[Smith v. State, 123 S.W.3d 456 (Tex. Crim. App. 2003)](https://www.courtlistener.com/opinion/<id>/<slug>/)`.
- RECAP filings and dockets link to their CourtListener docket or document page the same way.
- A case with no retrievable CourtListener URL is not cited.
- Texas statutes link to the `url` returned by `GetStatuteArray` (e.g., `https://tcss.legis.texas.gov/resources/PE/htm/PE.22.htm#22.01`), never a hand-built one. Format: `[Tex. Penal Code § 22.01](url)`; CCP as `Tex. Code Crim. Proc. art. 38.23`; Constitution as `Tex. Const. art. I, § 9`. A historical version carries its as-of date — `Tex. Penal Code § 22.01 (as in effect June 1, 2015)` — linked to the `GetStatuteBody` URL used.
- Table of Authorities entries: linked full citation, court, date, published/unpublished status, and a one-line note of what the case is cited for and which side it favors.
- List statutes in their own group in the Table of Authorities: linked citation, latest amendment and effective date (or the as-of date used), and what the provision is cited for.
- List briefs in their own group headed **Party Briefs (not authority)**: case number and court, filing party, filing date, and a link to the brief's SearchMedia URL taken from the case page.

## Final checks before delivering

- Every case was retrieved from CourtListener this session and read, not recalled.
- Every Texas statute was pulled from the Texas statutes service this session, quoted only from verbatim text (never a WebFetch summary), with its history note checked and its version matched to the controlling date.
- Every citation is linked with a URL taken from tool output.
- Supporting and contrary sections are both present and both sourced, or the absence of contrary authority is stated with the searches run.
- Quotations match the opinion text exactly.
- `analyze_citations` was run on the draft and flagged citations were resolved.
- Research Limits names what CourtListener could not confirm.
- The run stayed within its `budget` and the CourtListener rate limits, and any stop caused by a rate limit is reported with the reset time.
- When `briefs` is on, no brief is cited for a proposition of law, every brief cited was actually read, and every case first found in a brief was read in CourtListener before being cited.

This is research support for an attorney's review, not a filed work product; the attorney verifies authorities and current good-law status before relying on them.