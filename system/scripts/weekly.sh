#!/bin/bash
# ============================================================================
#  weekly.sh — the Sunday Paper, 09:00 on Sundays
# ============================================================================
#  Same pattern as newsletter.sh: one long instruction to the AI, settings
#  from config.sh, placeholders swapped at the bottom.
#
#  Two differences from the daily, both deliberate:
#   - It reads the week's daily editions first (Monday to Saturday: six), and
#     so the Sunday paper is a record of what actually happened, not a fresh
#     guess at the news.
#   - No repeat check when publishing. A weekly is expected to revisit the
#     week's stories; the publisher's check is for the dailies.
# ============================================================================

set -euo pipefail
cd "$(dirname "$0")"
source ./config.sh

read -r -d '' RESEARCH_PROMPT <<'PROMPT' || true
SUNDAY PAPER - RESEARCH PASS: assemble this week's Sunday Paper brief for {{PAPER}}. You are NOT writing the paper today. A second pass will write it from your brief alone, so the brief must carry everything the writer needs.

STEP 1 - READ THE WEEK'S DAILIES. Read {{REPO}}/editions/ - the six most recent YYYY-MM-DD.md files, Monday to Saturday, never the -weekly ones. Those are the record of what actually happened; do not invent stories that were not in them. Distil as you go - do not copy them into your reply.

STEP 2 - SEARCH SPARINGLY. At most 8 web searches in total and at most 6 page reads (batch URLs 3-4 per read call). Look only for: the week's genuinely significant UK news the dailies missed, one or two things that developed after a daily ran (follow-up, correction, consequence), any {{PLACE}} story that mattered beyond the county line (BBC News {{TOWN}}/{{PLACE}}, the {{TOWN}} Telegraph or {{PLACE}} Live), and one or two things due next week (votes, launches, releases, matches, TV premieres) with a date. Do not re-search what the dailies already reported and did not change. One search per question; never search again to confirm.

STEP 3 - WRITE THE BRIEF FILE. Write it to {{JOBS}}/brief-$(date -u +%F)-weekly.md with a heredoc and nothing else. Plain lines, no prose paragraphs, one item per line, in this exact form:

# WEEKLY BRIEF <date>
LEAD | <single biggest story of the week as a headline> | <url or DAILY>
STANDFIRST | <half a sentence on what kind of week it was>
BRIEF | <one-line entry> | <url>
... (6 to 8 BRIEF lines)
SECTION | <thread title> | <suggested angle, two or three sentences covering what was said and who said it>
... (2 to 3 SECTION lines; each must be grounded in the dailies or in a link you actually retrieved)
PAPERS | <short overlooked item from a daily> | <url or DAILY>
... (3 to 4 PAPERS lines)
AHEAD | <thing due next week> | <date> | <url or DAILY>
... (3 to 4 AHEAD lines)
SEARCH | site:xkcd.com <topic> | <url of the relevant comic page, or NONE>
CLOSING | <two or three sentences of reflective closing observation, in the paper's dry voice>

Rules for the brief:
- Every line must give a url unless the item came from the dailies, in which case the word DAILY.
- Never put a url in the brief that you did not actually retrieve; drop the item instead.
- The FULL text of the brief must be under 1200 words. Keep each SECTION angle to about 60 words - the writer expands it.
- Do not add a quotation, epigraph or attribution anywhere.
- Do not write the paper, do not publish, do not email.
PROMPT

read -r -d '' WRITE_PROMPT <<'PROMPT' || true
SUNDAY PAPER - WRITING PASS: write this week's Sunday Paper of {{PAPER}} from the brief file only, publish it, and email a pointer. Everything you need is in {{JOBS}}/brief-$(date -u +%F)-weekly.md - read that file first and work from it. Do NOT re-read the dailies and do NOT search the internet; the single exception is the xkcd line below.

STAGE 1 - WRITE IT. Write to {{REPO}}/editions/$(date -u +%F)-weekly.md with a heredoc. Shape:
- H1: the brief's LEAD Headline, no date in it.
- One plain standfirst line from the brief's STANDFIRST, phrased properly as a sentence (never a greeting, never mention the brief or the process).
- '## The week in brief' - the BRIEF lines, one line each, each a real story with a [source](url) where the brief gave one, in the style of a serious paper's week-in-review column.
- Two or three '## ' sections of proper length (150-300 words each) built from the SECTION lines. Choose from what the brief offers - do not force a fixed list of topics. Likely threads: UK politics and economy, the war or conflict story of the week, science and technology, and whatever dominated tabletop, Trek or Pokémon this week if it genuinely mattered.
- '## From the week's papers' - the PAPERS lines, each a short interesting item given a second life.
- '## The week ahead' - the AHEAD lines, each dated.
- The closing observation from the brief's CLOSING line, two or three sentences, longer and more reflective than the daily's one-liner.
Tone: the same dry British newspaper voice as the daily, but with room to breathe - proper sentences, developed argument, no bullet-point padding. Use only the brief's headline text, angles and URLs; do not invent facts, dates, numbers or quotes not in the brief, and do not add new source links. If the brief has SEARCH NONE, omit the xkcd line. Otherwise, put {{xkcd:NUMBER}} on its own line about a third of the way in, where NUMBER is the comic from the brief's SEARCH line - confirm its number on the page the brief gave (the one permitted read, or one 'site:xkcd.com' search if the brief gave none). Never invent a number, never pick a comic that only loosely fits.

STAGE 2 - NO QUOTE, BUT PULL WEATHER AND FORAGING. Do NOT write a closing quotation, epigraph or attribution, and do not start any line with '>': the publisher appends the curated quote from quotes.json automatically, so a quote written here appears twice at the foot of the page. Two pieces of the paper ARE script output and you must reproduce them exactly, character for character - do not paraphrase, summarise, tidy, "improve" or invent any of it, and never write a forecast or a foraging note yourself. The foraging block is the ONLY blockquote anywhere in the edition.
  Run: python3 {{JOBS}}/weather.py
  If it prints, insert that output in full immediately after the standfirst line, before the first section heading. If it prints nothing (it exits non-zero when the BBC feed is down), OMIT the weather block entirely rather than writing your own.
  Run: python3 {{JOBS}}/forage.py
  If it prints, insert that output in full as the very last thing in the file, after the closing observation. If it prints nothing, omit it.
Do not edit the scripts, their output, or the links they contain.

STAGE 3 - PUBLISH. Run: cd {{REPO}} && python3 {{JOBS}}/publish.py $(date -u +%F)-weekly and confirm it prints the published URL. It will also put a 'Sunday Paper' link at the top of the front page and in the archive. Do not let the weekly replace the front page's daily edition.

STAGE 4 - EMAIL. Send one email to {{EMAIL}} with subject '{{PAPER}} - The Sunday Paper - <week's headline short>'. Body: three or four lines only - the week's headline, the one detail that matters most, and a link to {{SITE}}/posts/$(date -u +%F)-weekly.html . It is a pointer, not a copy. Send one email, then stop.
PROMPT

subst() {
  local t="$1"
  t="${t//'{{JOBS}}'/$JOBS_DIR}"
  t="${t//'{{REPO}}'/$REPO_DIR}"
  t="${t//'{{SITE}}'/$SITE_URL}"
  t="${t//'{{EMAIL}}'/$EMAIL_TO}"
  t="${t//'{{PLACE}}'/$PLACE_NAME}"
  t="${t//'{{TOWN}}'/$PLACE_TOWN}"
  t="${t//'{{PAPER}}'/$PAPER_NAME}"
  printf '%s' "$t"
}

WRITE_TEXT="$(subst "$WRITE_PROMPT")"
BRIEF="$JOBS_DIR/brief-$(date -u +%F)-weekly.md"
rm -f "$BRIEF"

if [ "${DRY_RUN:-0}" = "1" ]; then
  echo "=== RESEARCH PASS ==="; echo; subst "$RESEARCH_PROMPT" | fold -s -w 110; echo
  echo "=== WRITING PASS ==="; echo; printf '%s' "$WRITE_TEXT" | fold -s -w 110; echo
  echo "=== brief path: $BRIEF ==="
  exit 0
fi

"$JOBS_DIR/run_prompt.sh" "Research Sunday Paper $(date +%F)" "$(subst "$RESEARCH_PROMPT")"

if [ ! -s "$BRIEF" ]; then
  echo "research pass produced no weekly brief at $BRIEF - stopping rather than writing an empty paper" >&2
  exit 1
fi
echo "weekly brief written: $(wc -w < "$BRIEF") words"

"$JOBS_DIR/run_prompt.sh" "Write Sunday Paper $(date +%F)" "$WRITE_TEXT"

