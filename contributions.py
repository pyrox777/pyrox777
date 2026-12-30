"""Expand the contribution row after Markscribe has rendered the profile."""

import json
import re
import sys
from string import Template
from urllib.parse import urlencode
from urllib.request import Request, urlopen


def contributions():
    params = urlencode({
        "q": "author:pyrox777 is:public -user:pyrox777",
        "sort": "created",
        "order": "desc",
        "per_page": 5,
    })
    request = Request("https://api.github.com/search/issues?" + params, headers={
        "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2026-03-10",
    })
    with urlopen(request, timeout=20) as response:
        result = json.load(response)
    if result["incomplete_results"] or not result["items"]:
        raise SystemExit("Incomplete or empty GitHub search. Keeping the current README.")
    return result["items"]


def render(row, item):
    # Treat titles as plain text inside Markdown links.
    title = " ".join(item["title"].split())
    title = re.sub(r"([\\`*_{}\[\]<>~|&])", r"\\\1", title)
    return row.substitute(
        date=item["created_at"][:10],
        kind="PR" if "pull_request" in item else "Issue",
        title=title,
        url=item["html_url"],
        repo="/".join(item["repository_url"].split("/")[-2:]),
        number=item["number"],
    )


if __name__ == "__main__":
    for line in sys.stdin:
        if line.startswith("@contribution "):
            row = Template(line.removeprefix("@contribution "))
            for item in contributions():
                sys.stdout.write(render(row, item))
        else:
            sys.stdout.write(line)
