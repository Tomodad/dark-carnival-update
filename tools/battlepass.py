"""Read the public Battlepass.ru Insanity build cards with a normal browser."""
import argparse
import json
import re
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = "https://battlepass.ru/dota2/temnyy-karnaval/balagan-bezumiya/geroi/"
SLUGS = {"bex": "bex-and-bogg", "shredder": "timbersaw", "windrunner": "windranger"}

CARDS = """panels => panels.map(panel => {
  const icons = css => [...panel.querySelectorAll(css)].map(i => i.getAttribute('src'))
  return {
    head: panel.querySelector('.p-head h3')?.textContent,
    description: panel.querySelector('.p-head p')?.textContent,
    count: [...panel.querySelectorAll('.kpi > div')].find(x => x.querySelector('dt')?.textContent.trim()==='Выборка')?.querySelector('dd')?.textContent,
    delta: panel.querySelector('.kpi .k-main dd')?.textContent,
    gear: icons('ul.items:not(.open) img'),
    opening: icons('ul.items.open img'),
    souvenirs: icons('.sv-start img, .sv-fin img')
  }
})"""


def collect(heroes):
    from playwright.sync_api import sync_playwright
    result = {}
    with sync_playwright() as pw:
        browser = pw.chromium.launch()
        context = browser.new_context(locale="ru-RU")
        # No textures, video or web fonts are required to read the cards.
        context.route("**/*", lambda route: route.abort() if route.request.resource_type
                      in {"image", "media", "font"} else route.continue_())
        for hero in heroes:
            slug = SLUGS.get(hero, hero.replace("_", "-"))
            for attempt in range(3):
                page = context.new_page()
                try:
                    page.goto(BASE + slug, wait_until="commit", timeout=22000)
                    panels = page.locator("article.panel:has(.p-head)")
                    panels.nth(len(heroes[hero])-1).wait_for(state="attached", timeout=22000)
                    if page.url.rstrip("/") != BASE + slug:
                        raise ValueError(f"{hero}: unexpected redirect")
                    result[hero] = panels.evaluate_all(CARDS)
                    print(hero, len(result[hero]), flush=True)
                    break
                except Exception as exc:
                    print(hero, attempt+1, str(exc).splitlines()[0], flush=True)
                    if attempt == 2:
                        raise
                    time.sleep(3 * (attempt + 1))
                finally:
                    page.close()
            time.sleep(1)
        browser.close()
    return result


def catalog():
    source = (ROOT / "dark_carnival/shop/synergies.lua").read_text("utf8")
    routes = source.split("scope.B.meta_routes={", 1)[1].split("\n}", 1)[0]
    heroes = {}
    for hero, body in re.findall(r"\t(\w+)=\{(.*?)\n\t\},", routes, re.S):
        heroes[hero] = dict(re.findall(r'path\("([^"]+)","(\w+)"', body))
    if len(heroes) != 31 or sum(map(len, heroes.values())) != 117:
        raise ValueError("review embedded catalog")
    return heroes


def icons(paths, kind):
    result = []
    for path in paths:
        match = re.fullmatch(r"/img/dota-carnival/" + kind + r"/([a-z0-9_-]+)-\d+\.webp", path)
        if not match:
            raise ValueError(f"unrecognized {kind} icon")
        key = match[1].replace("-", "_")
        if kind == "items" and key in (
            "force_boots", "tranquil_boots", "boots_of_bearing", "trident", "arcanists_armor",
            "ballista", "quickening_charm", "spell_prism", "trickster_cloak", "vermillion_robe",
        ):
            key = "dc_" + key
        result.append(key)
    return result


def build(pages, stamp, *, legacy=False):
    import zlib
    source = (ROOT / "dark_carnival/modern/build_data.lua").read_text("utf8")
    titles = dict(re.findall(r'\["([^"]+)"\] = "item_(\w+)"', source))
    heroes = catalog()
    lines = []
    for hero, skills in heroes.items():
        seen = set()
        for row in pages[hero]:
            skill = row["head"].split(" через ", 1)[1].strip()
            if skill not in skills or skill in seen:
                raise ValueError(f"{hero}: unknown or repeated build {skill}")
            seen.add(skill)
            description = row["description"]
            if "«Безумие»" not in description:
                raise ValueError(f"{hero}: unexpected difficulty")
            main = description.split("предметы — ", 1)[1].removesuffix(".").split(", ")
            core = [titles[name.upper()] for name in main]
            core = ["dc_trident" if key == "trident" else key for key in core]
            count = int("".join(row["count"].split()))
            delta = row["delta"].strip().replace("−", "-").replace(",", ".")
            if delta == "мало данных":
                delta = "_"
            elif re.fullmatch(r"[+-]?\d+(\.\d+)?\s*п\.п\.", delta):
                delta = delta.split("п")[0].strip().lstrip("+")
            else:
                raise ValueError(f"{hero}: invalid win rate difference")
            boot = icons(row["gear"][:1], "items")[0]
            if hero == "bex" and skill == "Engorge" and boot == "octarine_core":
                boot = "_"
            # The summary names only three items. Keep their order, followed by
            # every other end-of-run item, including situational relics.
            gear = icons(row["gear"], "items")
            if boot != "_":
                gear = gear[1:]
            if not (4 <= len(gear) <= 6 and len(set(gear)) == len(gear)
                    and len(core) == len(set(core)) == 3 and set(core) <= set(gear)):
                raise ValueError(f"{hero}/{skill}: incomplete end-of-run list {gear} vs {core}")
            if not legacy:
                core += [key for key in gear if key not in core]
            opening = icons(row["opening"], "items")
            relics = icons(row["souvenirs"], "souvenirs")
            lines.append("|".join((hero, str(list(skills).index(skill)+1), skills[skill], str(count), delta, boot,
                                   " ".join(core), " ".join(opening), " ".join(relics))))
        if seen != skills.keys():
            raise ValueError(f"{hero}: missing builds {skills.keys()-seen}")
    payload = ("\n".join(lines)+"\n").encode("ascii")
    return f"DCMETA{1 if legacy else 2}|{stamp}|{zlib.adler32(payload)}\n".encode() + payload


if __name__ == "__main__":
    from datetime import datetime, timezone
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    parser.add_argument("--legacy-output", type=Path)
    args = parser.parse_args()
    pages = collect(catalog())
    stamp = datetime.now(timezone.utc).strftime("%Y%m%d%H%M%S")
    args.output.write_bytes(build(pages, stamp))
    if args.legacy_output:
        args.legacy_output.write_bytes(build(pages, stamp, legacy=True))
