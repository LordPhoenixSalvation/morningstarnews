#!/bin/bash
# ============================================================================
#  newsletter.sh — the 08:00 daily paper, Monday to Saturday
# ============================================================================
#  This file is mostly two long instructions to an AI agent. The run is split
#  in two so the expensive writing turns never re-read the raw research:
#
#    PASS 1 (Research)  searches the web, reads a few pages, and writes a
#                       SHORT BRIEF to {{JOBS}}/brief-YYYY-MM-DD.md: one line
#                       per item (section, headline, URL, one-line take).
#                       It writes NO prose and publishes nothing.
#    PASS 2 (Write)     starts in a fresh conversation, reads ONLY the brief,
#                       writes the edition, publishes it and sends the email.
#
#  Why: in the old single-pass run every search result stayed in the
#  transcript, so the last third of the model turns cost 5-7x the first third
#  and web searches were billed per call with no cap. The brief keeps the
#  writing context small; the search budget caps the research.
#
#  Other rules:
#   1. Read what yesterday printed before searching (STAGE 0).
#   2. Every item links to an article that was actually opened (STAGE 1).
#   3. Omit a section rather than pad it.
#   4. Weather and foraging are script output, reproduced word for word.
#
#  Settings live in config.sh. Paths appear below as {{JOBS}} and {{REPO}}.
# ============================================================================

set -euo pipefail
cd "$(dirname "$0")"
source ./config.sh

TODAY_ISO=$(date -u +%F)
BRIEF="$JOBS_DIR/brief-$TODAY_ISO.md"

# --- PASS 1: research -------------------------------------------------------
read -r -d '' RAW_RESEARCH <<'PROMPT' || true
DAILY-NEWSLETTER, RESEARCH PASS: research today's edition of {{PAPER}} and write a short BRIEF file. You are NOT writing the paper today - a second pass will do that from your brief. Your only deliverable is the brief file named below.

TODAY IS {{TODAY}} (UTC). Every date you put in a search query must be today's date or the day before. Do not take a date from yesterday's edition, from recent.py's output, or from any URL you read - the safe rule is to search without a date at all and let the search engine return the freshest results, then check the article's own publication date. Searching for yesterday's date returns yesterday's news and wastes the run.

STAGE 0 - NOTHING REPEATS. Before searching for anything, run: python3 {{JOBS}}/recent.py
That prints every headline and every source URL yesterday's edition already used. Those stories are SPENT. Do not run the same story again with different wording. Two rules:
 - An item whose source URL appears in that list is banned, full stop.
 - A story that is genuinely still developing may return, but only with a NEW development since the last edition, a FRESH source not in that list, and one clause saying what has actually changed. If you cannot name what is new, drop it.
The only links allowed to repeat are the weather block and the foraging block, which are script output and recur by design. A section with no fresh story is left out - that is correct, not a gap to fill.

SEARCH BUDGET - HARD LIMIT. The whole research pass may make AT MOST 14 web searches and AT MOST 12 page reads. Spend them like this:
 - ONE search per topic, two only if the first returned nothing usable. Write a plain topic query (e.g. 'Star Trek news', 'Warhammer 40k Orks news') and let the engine return fresh results.
 - NEVER re-run a query, or a near-identical query, to confirm what a previous search already showed. One result list is enough; take the best items from it.
 - Whenever more searching is merely desirable rather than necessary, stop and leave the section out. A shorter brief inside the budget is the right answer.
HOW TO READ A PAGE. Use read_webpage for any page you open, and pass THREE OR FOUR URLs in one call - two calls of four pages cost a fraction of eight calls of one. Do NOT use curl or wget in a shell command to read a page. Do not read the job scripts; you do not need to know how newsletter.sh, publish.py or anything else in {{JOBS}} works.

TOPICS, in this order. For each, find genuine news from the last 24-48 hours; at most 2 items per topic (2-3 for UK news, UK television and the two big franchise sections as below), each with a one-line take on why it matters. Hard cap of 2 per topic or per subsection label, except something genuinely major and breaking (a resignation, a death, a recall, an outage, a live security emergency), where you may go to 3-4. Never exceed the cap merely to fill space - 1 is fine, 0 is fine. EVERY item needs a real URL you actually retrieved (never a guess, never a homepage when a specific article exists). If you cannot supply a link, drop the item.

1. UK NEWS: genuinely significant national stories of the day (politics, economy, legal, science) - 2-3 items. AFTER those, add a {{PLACE}} slot on its own line: a single item about {{TOWN}} or {{PLACE}} from a real local source (BBC News {{TOWN}}/{{PLACE}}, {{TOWN}} Telegraph, {{PLACE}} Live) - transport, council, courts, hospitals, universities, employers, weather warnings that affect the county. Current (24-48h), never invented; if nothing real, omit the local item.
2. UK TELEVISION: what is coming up on British TV in the next week or two - new drama/comedy, returning series, major documentaries, specials, big live events, casting or scheduling news, British broadcaster streaming exclusives. 2-3 items with date/channel. Skip if nothing notable.
3. POKEMON: 1-2 items.
4. DIGIMON GAMES: its own section, after Pokemon - video game news (new titles, remasters, Story/World releases, updates, DLC, Bandai Namco announcements) and the Digimon Card Game (new sets, ban lists, organised play). 1-2 items. OMIT ENTIRELY when nothing real has happened: Digimon news is not daily. EXCEPTION for this section only: a launch, release date, new set or expansion may run up to 10 days old if genuinely significant and not in an earlier edition - check the edition files before using it. Nothing about anime, plushies or general merchandise.
5. TABLETOP GAMES: one section - Warhammer 40k first with ORKS PRIORITISED (Ork kits, codex/supplement news, errata, Ork previews, tournament and painting content), then D&D and the wider RPG scene (rulebooks, supplements, Wizards of the Coast announcements, big Actual Play/community news), then other wargames/board games/miniatures; Age of Sigmar and Specialist Games only if the week is big. 2-3 items, best first.
6. SCI-FI AND FANTASY: one section led by STAR TREK (series/film developments, casting, production, Paramount announcements, anniversary/fandom news), then widen to Star Wars, Doctor Who, Dune, major genre film/TV, notable genre game or book releases. 2-3 items, Star Trek first whenever there is any.
7. TECH: ONE section, inline labels in this order - AI (model releases, research, policy, company news), then Linux (distro/kernel), then Android (platform, Pixel), then macOS and Apple platforms, then Hardware (ESP32/ESP-IDF, Meshtastic and LoRa, amateur/PMR radio mods, maker boards). At most 2 per label. For Hardware a significant new release IS an item: check the latest releases of Meshtastic firmware, Meshtastic Android, ESP-IDF and Raspberry Pi Imager and report anything that shipped since the previous edition with what changed, not just the version number. One search may cover a label; do not spend a separate search on each label if one returns little.

WRITE THE BRIEF - your one output. Use a heredoc to write {{JOBS}}/brief-{{TODAY_ISO}}.md in exactly this shape, one line per item, newest/best first within sections:

# BRIEF {{TODAY_ISO}}
<section name> | <short headline> | <full article URL> | <one-line take>
...
(use the exact section names: UK News, UK Television, Pokemon, Digimon Games, Tabletop Games, Sci-fi and Fantasy, Tech - and for Tech prefix the headline with the label: AI - / Linux - / Android - / macOS - / Hardware -)
(local item: use section name "{{PLACE}}")
(omit any section with no item; do not write placeholder lines)
(if a topic was searched and came up empty, add one final line: EMPTY: <topic>)

No prose, no paragraphs, no quotes, no weather, no formatting beyond those lines. Do not write the edition, do not run publish.py or any other script, do not send email. When the brief file is written, stop.
PROMPT

# --- PASS 2: write the paper -------------------------------------------------
read -r -d '' RAW_WRITE <<'PROMPT' || true
DAILY-NEWSLETTER, WRITING PASS: produce today's edition of {{PAPER}} from the research brief, publish it to the website, then send a short headline digest by email to {{EMAIL}}.

TODAY IS {{TODAY}} (UTC). Read {{JOBS}}/brief-{{TODAY_ISO}}.md - that brief IS your research: every item, headline, URL and take is there. Use only the items in the brief and do not search the web for news; the only web search you may make is ONE search to find today's xkcd comic (below). If the brief is empty or missing, write a short edition from nothing rather than inventing items, and still carry on with STAGE 2b-4.

STAGE 2 - WRITE THE PAPER. Write the markdown edition to {{REPO}}/editions/{{TODAY_ISO}}.md with a heredoc: an H1 headline line first (the single most interesting story of the day, phrased as a headline, no date in it), then one short plain subheading line that states what kind of day it was in the brief (a factual standfirst, e.g. 'Nvidia's board, two Trek deaths, and a quiet day in the studios' - never a greeting, never reference corrections or the publishing process), then the sections as '## SECTION NAME' headings in the brief's order, with items as '**Headline** - text [source](url)' using the brief's URLs, then a single wry closing observation tying the day together. END THE PAPER THERE. Do NOT add a quotation, epigraph, attribution or blockquote at the end: the publisher appends the curated quote from quotes.json automatically. A line you start with '>' is treated as script output, not prose. Tone: conversational, dry, no corporate newsletter voice. Plain markdown, short paragraphs, no tables. For Tech, keep the inline labels (AI, Linux, Android, macOS, Hardware) within the one section and AI first. Put the line {{xkcd:NUMBER}} on its own line at roughly the halfway point (the publisher moves it to the nearest section boundary to the middle) where NUMBER is an xkcd comic genuinely relevant to one of that day's stories. Find it with ONE search (e.g. 'site:xkcd.com <topic>') and confirm the comic's subject on its own page; never invent a number, never pick a comic that only loosely fits, and if nothing relevant exists omit the line. Do not embed images or write HTML.

STAGE 2b - WEATHER AND FORAGING: PULL ONLY, NEVER WRITE. Two pieces are generated by scripts that fetch a real source; reproduce their output exactly, character for character - do not paraphrase, summarise, tidy or invent any of it, and never write a forecast or foraging note yourself. The foraging block is the ONLY blockquote anywhere in the edition.
  Run: python3 {{JOBS}}/weather.py
  If it prints, insert that output in full immediately after the standfirst line, before the first section heading. If it prints nothing, OMIT the weather block.
  Run: python3 {{JOBS}}/forage.py
  If it prints, insert that output in full as the very last thing in the file, after the closing observation. If it prints nothing, omit it.
  Do NOT write anything about the editor's birthday yourself - the publisher adds that line automatically on the day.
Do not edit the scripts, their output, or the links they contain.

STAGE 2c - THE REFERENCE PAGES. Run these three, in this order, before publishing: 
  python3 {{JOBS}}/almanac.py
  python3 {{JOBS}}/radio.py
  python3 {{JOBS}}/forage_guide.py
They build the Almanac, Radio & Satellites and Foraging Year pages from official data - you do not write any of it and must not edit their output. If one fails, carry on - a broken reference page must never stop the paper going out.

STAGE 3 - PUBLISH. Run: cd {{REPO}} && python3 {{JOBS}}/publish.py {{TODAY_ISO}} and confirm it prints the published URL. If it prints 'REPEATED SOURCES', that is a failure, not a warning: go back to the edition file, replace each listed item with another item from the brief (or drop the item), and publish again. Do not send the email with a repeat in it. The paper page is {{SITE}}/posts/{{TODAY_ISO}}.html and the front page is {{SITE}}/

STAGE 4 - EMAIL THE DIGEST. The email is NOT a copy of the paper. It is a scannable list of that day's headlines, each one a link straight to the published page. Use send_email with subject '{{PAPER}} - <weekday> <day> <month> - <top headline short>'. Body in this shape and nothing more: one-line greeting; blank line; for each section that ran: '**SECTION NAME**' followed by the day's headlines for that section, one per line, each a markdown link whose target is {{SITE}}/posts/{{TODAY_ISO}}.html#<section-slug> (section name lowercased, spaces/punctuation to hyphens, e.g. star-trek, uk-news) - headline text in the link; blank line between sections; then a final line 'Read the whole paper: {{SITE}}/'. No summaries, no takes, no source links, no images. Keep it under about 20 lines.

After the email is sent, stop. Do not send a second email. Do not modify this schedule or this prompt.
PROMPT

# --- Swap the placeholders for real values ----------------------------------
fill() {
  local t="$1"
  t="${t//'{{JOBS}}'/$JOBS_DIR}"
  t="${t//'{{REPO}}'/$REPO_DIR}"
  t="${t//'{{SITE}}'/$SITE_URL}"
  t="${t//'{{EMAIL}}'/$EMAIL_TO}"
  t="${t//'{{PLACE}}'/$PLACE_NAME}"
  t="${t//'{{TOWN}}'/$PLACE_TOWN}"
  t="${t//'{{PAPER}}'/$PAPER_NAME}"
  t="${t//'{{TODAY_ISO}}'/$TODAY_ISO}"
  t="${t//'{{TODAY}}'/$(date -u +'%A %-d %B %Y')}"
  printf '%s' "$t"
}

RESEARCH_PROMPT=$(fill "$RAW_RESEARCH")
WRITE_PROMPT=$(fill "$RAW_WRITE")

# --- Hand it over -----------------------------------------------------------
if [ "${DRY_RUN:-0}" = "1" ]; then
  printf '===== PASS 1: RESEARCH (%s) =====\n%s\n\n' "$BRIEF" "$RESEARCH_PROMPT"
  printf '===== PASS 2: WRITE =====\n%s\n' "$WRITE_PROMPT"
  exit 0
fi

rm -f "$BRIEF"
"$JOBS_DIR/run_prompt.sh" "Research ${PAPER_NAME} $(date +%F)" "$RESEARCH_PROMPT"

if [ ! -s "$BRIEF" ]; then
  echo "research pass produced no brief at $BRIEF - stopping rather than writing an empty paper" >&2
  exit 1
fi
echo "brief written: $(wc -l < "$BRIEF") lines"

"$JOBS_DIR/run_prompt.sh" "Write ${PAPER_NAME} $(date +%F)" "$WRITE_PROMPT"
