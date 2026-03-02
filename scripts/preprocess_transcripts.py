#!/usr/bin/env python3
"""
preprocess_transcripts.py

Reads all Lenny's Podcast .txt transcripts and produces a curated
lennys_excerpts.json — a lightweight knowledge base bundled in the iOS app.

Usage:
    python3 scripts/preprocess_transcripts.py

Output:
    Unicorn/Resources/lennys_excerpts.json
"""

import os
import json
import re
from pathlib import Path

TRANSCRIPTS_DIR = Path("/Users/phanisairammunipalli/Documents/iamphanisairam/lennys-transcripts")
OUTPUT_FILE = Path(__file__).parent.parent / "Unicorn" / "Resources" / "lennys_excerpts.json"

# PM topic categories and their keyword signals
TOPIC_KEYWORDS = {
    "product_strategy":     ["roadmap", "strategy", "vision", "north star", "prioritize", "bets", "opportunity"],
    "discovery":            ["discovery", "user research", "customer", "problem space", "interview", "validate"],
    "team_leadership":      ["team", "engineer", "hiring", "culture", "trust", "morale", "manager", "autonomy"],
    "pivoting":             ["pivot", "change direction", "bet wrong", "course correct", "iterate", "adapt"],
    "metrics":              ["metric", "kpi", "growth", "retention", "conversion", "data", "north star metric"],
    "go_to_market":         ["launch", "gtm", "sales", "enterprise", "marketing", "distribution", "channel"],
    "fundraising":          ["fundraise", "investor", "series a", "valuation", "board", "vc", "pitch"],
    "execution":            ["execution", "ship", "sprint", "deadline", "velocity", "delivery", "ops"],
    "stakeholder":          ["stakeholder", "executive", "ceo", "founder", "alignment", "communication"],
    "product_market_fit":   ["product market fit", "pmf", "retention", "engagement", "love", "churn"],
}

# Patterns to SKIP (ads, intros, sponsor reads)
SKIP_PATTERNS = [
    r"brought to you by",
    r"check out .{1,40} at ",
    r"visit .{1,40}\.com",
    r"use code .{1,20} at checkout",
    r"sign up at",
    r"go to .{1,40}\.com",
    r"this episode is sponsored",
    r"our sponsor",
    r"flatfile\.com",
    r"whimsical\.com",
    r"\(\d{2}:\d{2}\)",   # timestamps
]
SKIP_RE = re.compile("|".join(SKIP_PATTERNS), re.IGNORECASE)

# Min / max characters for a useful excerpt
MIN_LEN = 120
MAX_LEN = 600

# Max excerpts per transcript
MAX_PER_TRANSCRIPT = 4

# Total cap to keep the JSON lean (~1.5MB)
GLOBAL_CAP = 1200


def classify_topic(text: str) -> str:
    text_low = text.lower()
    best_topic, best_score = "general", 0
    for topic, keywords in TOPIC_KEYWORDS.items():
        score = sum(1 for kw in keywords if kw in text_low)
        if score > best_score:
            best_score, best_topic = score, topic
    return best_topic


def extract_speaker(filename: str) -> str:
    """Turn 'Marty Cagan 2.0.txt' → 'Marty Cagan'"""
    name = Path(filename).stem
    # Remove trailing version numbers like '2.0' or 'Live'
    name = re.sub(r"\s+(2\.0|3\.0|Live|live)$", "", name, flags=re.IGNORECASE)
    return name.strip()


def extract_insights(filepath: Path, speaker: str) -> list[dict]:
    try:
        text = filepath.read_text(encoding="utf-8", errors="ignore")
    except Exception as e:
        print(f"  ⚠ Could not read {filepath.name}: {e}")
        return []

    # Split on speaker turns — look for "Speaker Name (00:00):" pattern
    # or just split into paragraph-like chunks
    paragraphs = re.split(r"\n{2,}", text)

    insights = []
    seen_starts: set[str] = set()

    for para in paragraphs:
        para = para.strip()
        if len(para) < MIN_LEN:
            continue
        # Skip if it looks like an ad or timestamp line
        if SKIP_RE.search(para):
            continue
        # Skip if it's Lenny's intro/question (we want the guest's wisdom)
        if para.startswith("Lenny ("):
            continue
        # Trim to max length
        excerpt = para[:MAX_LEN]
        # De-duplicate by first 60 chars
        key = excerpt[:60]
        if key in seen_starts:
            continue
        seen_starts.add(key)

        topic = classify_topic(excerpt)
        insights.append({
            "speaker": speaker,
            "topic": topic,
            "insight": excerpt
        })

        if len(insights) >= MAX_PER_TRANSCRIPT:
            break

    return insights


def main():
    if not TRANSCRIPTS_DIR.exists():
        print(f"❌ Transcripts directory not found: {TRANSCRIPTS_DIR}")
        return

    files = sorted(TRANSCRIPTS_DIR.glob("*.txt"))
    print(f"📚 Found {len(files)} transcripts in {TRANSCRIPTS_DIR}")

    all_excerpts: list[dict] = []

    for f in files:
        speaker = extract_speaker(f.name)
        insights = extract_insights(f, speaker)
        all_excerpts.extend(insights)
        if insights:
            print(f"  ✓ {speaker}: {len(insights)} excerpts")
        if len(all_excerpts) >= GLOBAL_CAP:
            print(f"  ⏹ Reached global cap of {GLOBAL_CAP} excerpts")
            break

    # Shuffle for variety (stable sort to keep reproducible)
    import random
    random.seed(42)
    random.shuffle(all_excerpts)
    all_excerpts = all_excerpts[:GLOBAL_CAP]

    OUTPUT_FILE.parent.mkdir(parents=True, exist_ok=True)
    with open(OUTPUT_FILE, "w", encoding="utf-8") as out:
        json.dump(all_excerpts, out, ensure_ascii=False, indent=2)

    size_kb = OUTPUT_FILE.stat().st_size / 1024
    print(f"\n✅ Wrote {len(all_excerpts)} excerpts → {OUTPUT_FILE}")
    print(f"   File size: {size_kb:.1f} KB")

    # Topic distribution
    from collections import Counter
    topics = Counter(e["topic"] for e in all_excerpts)
    print("\nTopic distribution:")
    for topic, count in topics.most_common():
        print(f"   {topic:25s} {count}")


if __name__ == "__main__":
    main()
