"""Check the modular project or create the transport file for a tagged release."""
import argparse
import hashlib
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "scripts" if (ROOT / "scripts/dark_carnival/main.lua").exists() else ROOT
SOURCE = BASE / "dark_carnival"


def collect():
    modules = {}
    for path in sorted(SOURCE.rglob("*.lua")):
        name = path.relative_to(SOURCE).with_suffix("").as_posix()
        if name == "dark_carnival":  # delivery tag, verified against the rebuild below
            continue
        if not re.fullmatch(r"[a-z][a-z0-9_]*(?:/[a-z][a-z0-9_]*)*", name) or "__" in name or "_/" in name or len(name) > 90:
            raise ValueError(f"Invalid module path {name}")
        code = path.read_text(encoding="utf-8").rstrip() + "\n"
        if not code.startswith("return ") or "\n-- @dc-end\n" in code:
            raise ValueError(f"Invalid module {name}")
        if re.search(r"\b_ENV\b", code):
            raise ValueError(f"Umbrella forbids explicit _ENV in {name}")
        modules[name] = code
    for name in ("main", "core/catalog", "core/settings", "core/release", "modern/updater"):
        if name not in modules:
            raise ValueError(f"Missing module {name}")
    settings = modules["core/settings"]
    version = re.search(r'^local DC_VERSION = "(\d{1,3}\.\d{1,3}\.\d{1,3})"$', settings, re.M)
    if not version or 'local UPDATE_REPO = "int3re/dark-carnival-update"' not in settings:
        raise ValueError("Check DC_VERSION and UPDATE_REPO in core/settings.lua")
    version = version[1]
    pointer = ROOT / "latest.txt"
    if pointer.exists() and pointer.read_text(encoding="utf-8").strip() != version:
        raise ValueError("latest.txt and DC_VERSION must match")
    catalog = modules["core/catalog"]
    groups = set(re.findall(r'^\s*\["([a-z_/]+)"\] = \{', catalog, re.M))
    refs = set(re.findall(r'"([a-z][a-z_/]*)",', catalog))
    refs.update(re.findall(r'(?:add|start)\([^,\n]+, [^\n]*"([a-z_/]+)"\)', modules["main"]))
    refs.update(re.findall(r'\bimport\("([a-z_/]+)"\)', "\n".join(modules.values())))
    missing = refs - groups - modules.keys()
    unused = modules.keys() - refs - {"main"}
    if missing or unused:
        raise ValueError(f"Missing {sorted(missing)}, unreachable {sorted(unused)}")
    return version, modules


def bundle(version, modules):
    # The 3.6.1 updater checks this header and the trailing return before installing.
    lines = ["-- @dc-part core/bootstrap", f'local DC_VERSION = "{version}"',
             'local UPDATE_REPO = "int3re/dark-carnival-update"',
             "local factories = {}", f"-- @dc-count {len(modules)}"]
    for name, code in modules.items():
        lines.append(f'factories["{name}"] = function()\n{code}end\n-- @dc-end')
    lines.extend(["local function import(name)", "\treturn assert(factories[name], name)()",
                  "end", 'local suite = import("main")(import)', "return suite", ""])
    return "\n".join(lines).encode("utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["check", "build"])
    parser.add_argument("--output", type=Path, default=ROOT / "dist/dark_carnival.lua")
    args = parser.parse_args()
    version, modules = collect()
    data = bundle(version, modules)
    delivery = SOURCE / "dark_carnival.lua"
    if delivery.exists() and delivery.read_bytes() != data:
        parser.error("Tag delivery file does not match the modules")
    if args.command == "build":
        dest = args.output.resolve()
        if dest == SOURCE.resolve() or SOURCE.resolve() in dest.parents or dest in {
            (BASE / "dark_carnival.lua").resolve(), (BASE / "dark_carnivalv2.1.lua").resolve()
        }:
            parser.error("Choose an output outside the working modules and entry point")
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(data)
        print(dest)
    print(f"{version} | {len(modules)} modules | {len(data)} bytes | SHA256 {hashlib.sha256(data).hexdigest()}")


if __name__ == "__main__":
    main()
