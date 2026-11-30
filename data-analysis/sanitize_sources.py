#!/usr/bin/env python3
"""Strip scripts and third-party credentials from the downloaded copies in sources/.

Saved web pages carry their publishers' API keys (Google Maps, analytics, and so on) in
<script> tags, in commented-out markup and in URL query strings. They are not ours, but
committing them sets off GitHub's secret scanning. This removes, from every text file under
sources/:

  - <script>...</script> elements (HTML files only);
  - HTML comments, which often hold commented-out <script> and <link> tags (HTML files only);
  - anything shaped like a well-known credential (Google API keys, AWS access keys, GitHub and
    Slack tokens, Stripe live keys, JWTs, ...), replaced by REDACTED;
  - the values of credential-looking URL parameters (key=, api_key=, access_token=, ...).

The text a figure is checked against is untouched.

  python3 data-analysis/sanitize_sources.py              # clean every file under sources/
  python3 data-analysis/sanitize_sources.py FILE ...     # clean just these files
  python3 data-analysis/sanitize_sources.py --check      # change nothing; exit 1 if anything would change

The pre-commit hook in .githooks/ runs it on staged files under sources/, and CI runs --check.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent  # the repository (this file is in data-analysis/)
SOURCES = ROOT / "sources"

HTML_SUFFIXES = {".html", ".htm", ".xhtml"}
TEXT_SUFFIXES = HTML_SUFFIXES | {".txt", ".json", ".jsonl", ".csv", ".md", ".xml", ".svg", ".js", ".prj"}

REDACTED = "REDACTED"

# Credential formats with a distinctive prefix, so they are safe to match anywhere.
CREDENTIALS = re.compile(
    r"AIza[0-9A-Za-z_-]{35}"  # Google API key
    r"|(?:AKIA|ASIA)[0-9A-Z]{16}"  # AWS access key ID
    r"|gh[pousr]_[0-9A-Za-z]{36,}"  # GitHub token
    r"|github_pat_[0-9A-Za-z_]{50,}"
    r"|xox[abprs]-[0-9A-Za-z-]{10,}"  # Slack token
    r"|(?:sk|rk)_live_[0-9A-Za-z]{20,}"  # Stripe secret key
    r"|SG\.[0-9A-Za-z_-]{22}\.[0-9A-Za-z_-]{43}"  # SendGrid
    r"|ya29\.[0-9A-Za-z_-]{20,}"  # Google OAuth access token
    r"|eyJ[0-9A-Za-z_-]{10,}\.eyJ[0-9A-Za-z_-]{10,}\.[0-9A-Za-z_-]{10,}"  # JWT
)

# URL query parameters whose value is a credential, as in ?key=... or &amp;access_token=...
KEY_PARAM = re.compile(
    r"(?<=[?&;])((?:api[_-]?key|apikey|key|access[_-]?token|token|client[_-]?secret|secret)=)"
    r"[0-9A-Za-z_.~%-]{12,}",
    re.IGNORECASE,
)

# The elements and comments to drop. Comments inside <script> or <style> are not comments, and a
# <script> inside a comment is not a script, so scan left to right rather than use separate regexes.
HTML_TOKEN = re.compile(r"<!--|<(script|style)\b", re.IGNORECASE)
HTML_END = {
    "comment": re.compile(r"-->"),
    "script": re.compile(r"</script\s*>", re.IGNORECASE),
    "style": re.compile(r"</style\s*>", re.IGNORECASE),
}


def strip_html(text: str) -> str:
    out = []
    pos = 0
    while (m := HTML_TOKEN.search(text, pos)) is not None:
        kind = (m.group(1) or "comment").lower()
        end = HTML_END[kind].search(text, m.end())
        stop = len(text) if end is None else end.end()
        out.append(text[pos : m.start()])
        if kind == "style":
            out.append(text[m.start() : stop])
        pos = stop
    out.append(text[pos:])
    return "".join(out)


def sanitize(text: str, html: bool) -> str:
    if html:
        text = strip_html(text)
    text = CREDENTIALS.sub(REDACTED, text)
    return KEY_PARAM.sub(lambda m: m.group(1) + REDACTED, text)


def candidates(args: list[str]) -> list[Path]:
    paths = [Path(a).resolve() for a in args] if args else sorted(SOURCES.rglob("*"))
    return [p for p in paths if p.is_file() and p.suffix.lower() in TEXT_SUFFIXES]


def main() -> int:
    args = sys.argv[1:]
    check = "--check" in args
    args = [a for a in args if a != "--check"]

    changed = []
    for path in candidates(args):
        raw = path.read_bytes()
        # Decode losslessly whatever the encoding, so untouched bytes are written back as they were.
        text = raw.decode("utf-8", errors="surrogateescape")
        clean = sanitize(text, path.suffix.lower() in HTML_SUFFIXES)
        if clean == text:
            continue
        changed.append(path)
        if not check:
            path.write_bytes(clean.encode("utf-8", errors="surrogateescape"))

    for path in changed:
        print(path.relative_to(ROOT) if path.is_relative_to(ROOT) else path)
    if check and changed:
        print(
            f"{len(changed)} file(s) contain scripts or credentials; run python3 data-analysis/sanitize_sources.py",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
