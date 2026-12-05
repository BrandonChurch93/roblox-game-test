"""Checks that every Config key named in the kit's documents exists in the data the generator writes.

Reference only. A name like `Balance.NestRespawnSeconds` or `Homes.Tiers[tier].Incubators` in backticks is resolved
against the generated tables. An index in brackets stands for any row."""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import generate_config as G  # noqa: E402

REPO = G.REPO
DOCS = [os.path.join(REPO, "CLAUDE.md"), os.path.join(REPO, "docs", "partner.md")] + sorted(
    os.path.join(REPO, "kit", f) for f in os.listdir(os.path.join(REPO, "kit")) if f.endswith(".md") and not f.startswith("06-"))
TOKEN = re.compile(r"`((?:Config/)?[A-Z][A-Za-z]+(?:\.[A-Za-z_][A-Za-z0-9_]*|\[[^\]`]*\])+)`")
# Modules the Builder creates during the build, and names that are not Config (Roblox classes, services, code modules).
BUILDER_MODULES = {"WorldPalette", "Lighting", "HomePalette", "Budgets", "VehiclePhysics", "VehicleLooks"}


def first(node):
    if isinstance(node, dict):
        return next(iter(node.values()))
    return node[0]


def resolve(tok):
    tok = tok.replace("Config/", "")
    parts = re.findall(r"[A-Za-z_][A-Za-z0-9_]*|\[[^\]]*\]", tok)
    mod = parts[0]
    if mod not in G.WRITTEN:
        return None
    node = G.WRITTEN[mod]
    for p in parts[1:]:
        if p.startswith("["):
            if isinstance(node, dict) and "ById" in node:
                node = node["ById"]
            if not isinstance(node, (dict, list)) or not node:
                return False
            key = p[1:-1].strip("\"'")
            if isinstance(node, dict) and key in node:
                node = node[key]
            else:
                node = first(node)
            continue
        if isinstance(node, dict) and p in node:
            node = node[p]
        elif isinstance(node, dict) and "ById" in node and isinstance(node["ById"], dict) and p in first(node["ById"]):
            node = first(node["ById"])[p]
        elif isinstance(node, list) and node and isinstance(node[0], dict) and p in node[0]:
            node = node[0][p]
        elif isinstance(node, dict) and "ById" in node and p in node["ById"]:
            node = node["ById"][p]
        else:
            return False
    return True


def main():
    G.emit_all()
    bad, ok = [], 0
    for path in DOCS:
        for n, line in enumerate(open(path, encoding="utf-8"), start=1):
            for tok in TOKEN.findall(line):
                mod = tok.replace("Config/", "").split(".")[0].split("[")[0]
                if mod in BUILDER_MODULES:
                    continue
                r = resolve(tok)
                if r is None:
                    continue
                if r:
                    ok += 1
                else:
                    bad.append((os.path.relpath(path, REPO), n, tok))
    print("config references that resolve:", ok)
    if bad:
        print("unresolved:", len(bad))
        for b in bad:
            print("  ", b)
        sys.exit(1)
    print("unresolved: 0")


if __name__ == "__main__":
    main()
