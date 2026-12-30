#!/usr/bin/env python3
"""Fetch the news feeds for the web build.

A browser cannot read the RSS feeds directly - Google News, Times of India,
The Hindu and NDTV send no CORS header, so the page is not allowed to read
them. The deploy job runs this script instead and saves one small JSON file
per category next to the web app, so the page reads its own origin.

Usage:  python3 tools/fetch_news.py build/web/news
"""

import html
import json
import os
import re
import sys
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / "tools" / "news_sources.json"

MAX_ITEMS = 60
TIMEOUT = 20
UA = "Mozilla/5.0 (Linux; Android) DailyNews/1.0"


def clean(text: str) -> str:
    """Strip tags and entities, collapse whitespace - same as the app."""
    text = re.sub(r"<[^>]*>", " ", text or "")
    text = html.unescape(text)
    return re.sub(r"\s+", " ", text).strip()


def text_of(node, tag: str) -> str:
    el = node.find(tag)
    if el is None or el.text is None:
        return ""
    return el.text.strip()


def host_name(link: str) -> str:
    try:
        host = urllib.parse.urlparse(link).hostname or ""
        host = host.replace("www.", "", 1)
        return host.split(".")[0] if host else ""
    except Exception:
        return ""


def parse_date(raw: str):
    if not raw:
        return None
    raw = raw.strip()
    try:
        dt = parsedate_to_datetime(raw)
        if dt.tzinfo is None:
            dt = dt.replace(tzinfo=timezone.utc)
        return dt
    except Exception:
        pass
    try:
        return datetime.fromisoformat(raw.replace("Z", "+00:00"))
    except Exception:
        return None


def parse_feed(xml_text: str):
    """RSS -> list of items, de-duplicated by title, newest first."""
    try:
        root = ET.fromstring(xml_text)
    except ET.ParseError:
        return []

    items = []
    seen = set()

    for node in root.iter("item"):
        title = text_of(node, "title")
        link = text_of(node, "link")
        if not title or not link:
            continue

        source = text_of(node, "source") or host_name(link)
        suffix = f" - {source}"
        if source and title.endswith(suffix):
            title = title[: -len(suffix)]
        if title in seen:
            continue
        seen.add(title)

        summary = clean(text_of(node, "description"))
        if summary.lower().startswith(title.lower()):
            summary = summary[len(title):].strip()
        if source and summary.lower().startswith(source.lower()):
            summary = summary[len(source):].strip()

        when = parse_date(text_of(node, "pubDate"))
        items.append(
            {
                "title": title,
                "link": link,
                "source": source or "Daily News",
                "summary": summary,
                "publishedAt": when.isoformat() if when else None,
            }
        )

    # Newest first; items with no date keep the order the feed gave them.
    indexed = list(enumerate(items))
    indexed.sort(
        key=lambda pair: (
            0 if pair[1]["publishedAt"] else 1,
            -(parse_date(pair[1]["publishedAt"]).timestamp()
              if pair[1]["publishedAt"] else 0),
            pair[0],
        )
    )
    return [item for _, item in indexed][:MAX_ITEMS]


def fetch(url: str) -> str:
    request = urllib.request.Request(
        url,
        headers={
            "User-Agent": UA,
            "Accept": "application/rss+xml, application/xml, text/xml, */*",
        },
    )
    with urllib.request.urlopen(request, timeout=TIMEOUT) as res:
        return res.read().decode("utf-8", "replace")


def main() -> int:
    out_dir = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / "build" / "web" / "news")
    out_dir.mkdir(parents=True, exist_ok=True)

    sources = json.loads(SOURCES.read_text())
    saved = 0

    for category in sources["categories"]:
        label = category["label"]
        items = []
        for url in category["urls"]:
            try:
                items = parse_feed(fetch(url))
            except Exception as error:  # noqa: BLE001
                print(f"  {label}: {url} failed ({error})")
                items = []
            if items:
                print(f"  {label}: {len(items)} stories from {url}")
                break

        path = out_dir / f"{label.lower()}.json"
        if items:
            path.write_text(
                json.dumps(
                    {
                        "category": label,
                        "updatedAt": datetime.now(timezone.utc).isoformat(),
                        "items": items,
                    },
                    ensure_ascii=False,
                )
            )
            saved += 1
        elif path.exists():
            # Keep the copy from the last run instead of publishing an empty one.
            print(f"  {label}: all feeds failed, keeping the old file")
        else:
            print(f"  {label}: all feeds failed")

    print(f"Saved {saved} of {len(sources['categories'])} categories into {out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
