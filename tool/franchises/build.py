import json
import math
import os
import sys
import time
import urllib.parse
import urllib.request
from collections import Counter
from datetime import date, datetime, timezone

API = "https://api.themoviedb.org/3"
IMAGES = "https://image.tmdb.org/t/p"
HERE = os.path.dirname(os.path.abspath(__file__))
TOKEN = os.environ["TMDB_READ_TOKEN"]
TODAY = date.today().isoformat()


def get(path, **query):
    query.setdefault("language", "en-US")
    url = f"{API}{path}?{urllib.parse.urlencode(query)}"
    request = urllib.request.Request(
        url,
        headers={"Authorization": f"Bearer {TOKEN}", "Accept": "application/json", "User-Agent": "my-watch-history-franchises/1.0"},
    )
    for attempt in range(4):
        try:
            with urllib.request.urlopen(request, timeout=20) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            if error.code == 429 or error.code >= 500:
                time.sleep(2 ** attempt)
                continue
            raise
        except urllib.error.URLError:
            time.sleep(2 ** attempt)
    raise RuntimeError(f"TMDB failed for {path}")


def norm(text):
    return "".join(c for c in (text or "").lower() if c.isalnum())


def pick(results, name, key):
    if not results:
        return None
    for r in results:
        if norm(r.get(key)) == norm(name):
            return r
    return results[0]


def item(kind, m):
    released = m.get("release_date") if kind == "movie" else m.get("first_air_date")
    return {
        "id": f"{kind}:{m['id']}",
        "kind": kind,
        "name": m.get("title") or m.get("name") or "",
        "date": released or "",
        "votes": m.get("vote_count") or 0,
        "popularity": m.get("popularity") or 0.0,
        "genres": m.get("genre_ids") or [g["id"] for g in m.get("genres", [])],
        "poster": m.get("poster_path"),
        "backdrop": m.get("backdrop_path"),
        "language": m.get("original_language"),
    }


def listed(entry):
    entry["listed"] = True
    return entry


def keep(entry):
    if not entry["date"] or entry["date"] > TODAY:
        return False
    if entry.get("listed") and (99 in entry["genres"] or entry["votes"] < 50):
        return False
    return True


def from_collection(name, log):
    found = pick(get("/search/collection", query=name).get("results", []), name, "name")
    if not found:
        log.append(f"  collection not found: {name}")
        return []
    data = get(f"/collection/{found['id']}")
    log.append(f"  collection {name} -> {data.get('name')} ({len(data.get('parts', []))} parts)")
    return [listed(item("movie", p)) for p in data.get("parts", [])]


def from_keyword(name, log):
    found = pick(get("/search/keyword", query=name).get("results", []), name, "name")
    if not found:
        log.append(f"  keyword not found: {name}")
        return []
    out = []
    for page in range(1, 4):
        data = get("/discover/movie", with_keywords=found["id"], sort_by="primary_release_date.asc", page=page, include_adult="false")
        out += [listed(item("movie", m)) for m in data.get("results", [])]
        if page >= data.get("total_pages", 1):
            break
    log.append(f"  keyword {name} -> {found['name']} ({len(out)} films)")
    return out


def from_search(kind, name, year, log):
    key = "first_air_date_year" if kind == "tv" else "primary_release_year"
    results = get(f"/search/{kind}", query=name, **{key: year}).get("results", [])
    if not results:
        results = get(f"/search/{kind}", query=name).get("results", [])
    found = pick(results, name, "name" if kind == "tv" else "title")
    if not found:
        log.append(f"  {kind} not found: {name} ({year})")
        return []
    hit = item(kind, found)
    log.append(f"  {kind} {name} ({year}) -> {hit['name']} {hit['date'][:4]}")
    return [hit]


def build_one(seed, genre_names, log):
    log.append(seed["id"])
    parts = []
    for name in seed.get("collection", []):
        parts += from_collection(name, log)
    if "keyword" in seed:
        parts += from_keyword(seed["keyword"], log)
    for name, year in seed.get("movie", []):
        parts += from_search("movie", name, year, log)
    for name, year in seed.get("tv", []):
        parts += from_search("tv", name, year, log)

    seen = set()
    items = []
    for p in parts:
        if p["id"] in seen or not keep(p):
            continue
        seen.add(p["id"])
        items.append(p)
    items.sort(key=lambda p: p["date"])
    if len(items) < 2:
        log.append("  skipped: fewer than two released titles")
        return None

    votes = sum(p["votes"] for p in items)
    heat = sum(p["popularity"] for p in items)
    score = round(math.log10(1 + votes) * 10 + math.log10(1 + heat) * 4, 3)
    genres = Counter(genre_names.get(g) for p in items for g in p["genres"])
    genres.pop(None, None)
    films = sum(1 for p in items if p["kind"] == "movie")
    series = len(items) - films
    subtitle = " · ".join(
        x for x in [
            f"{films} film{'s' if films != 1 else ''}" if films else "",
            f"{series} series" if series else "",
        ] if x
    )
    lead = max(items, key=lambda p: (p["backdrop"] is not None, p["votes"]))
    anime = seed.get("anime", False) or (
        16 in {g for p in items for g in p["genres"]} and Counter(p["language"] for p in items).most_common(1)[0][0] == "ja"
    )
    return {
        "id": seed["id"],
        "name": seed["name"],
        "subtitle": subtitle,
        "items": [p["id"] for p in items],
        "storyOrder": [],
        "phases": [],
        "popularity": score,
        "genres": [g for g, _ in genres.most_common(4)],
        "poster": f"{IMAGES}/w342{lead['poster']}" if lead["poster"] else None,
        "backdrop": f"{IMAGES}/w780{lead['backdrop']}" if lead["backdrop"] else None,
        "anime": anime,
        "years": f"{items[0]['date'][:4]} to {items[-1]['date'][:4]}",
    }


def main():
    out_path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "assets", "catalog", "franchises.json")
    with open(os.path.join(HERE, "seeds.json")) as f:
        seeds = json.load(f)
    genre_names = {}
    for kind in ("movie", "tv"):
        for g in get(f"/genre/{kind}/list")["genres"]:
            genre_names[g["id"]] = {"Action & Adventure": "Action", "Sci-Fi & Fantasy": "Science Fiction", "War & Politics": "War"}.get(g["name"], g["name"])
    log = []
    franchises = [f for f in (build_one(s, genre_names, log) for s in seeds) if f]
    franchises.sort(key=lambda f: -f["popularity"])
    for rank, f in enumerate(franchises, 1):
        f["rank"] = rank
    payload = {
        "version": 1,
        "updatedAt": datetime.now(timezone.utc).replace(microsecond=0).isoformat(),
        "franchises": franchises,
    }
    with open(out_path, "w") as f:
        json.dump(payload, f, ensure_ascii=False, separators=(",", ":"))
    with open(os.environ.get("FRANCHISE_REPORT", "franchises-report.txt"), "w") as f:
        f.write("\n".join(log) + "\n")
    print(f"{len(franchises)} franchises written to {out_path}")


if __name__ == "__main__":
    main()
