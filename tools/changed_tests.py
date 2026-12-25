#!/usr/bin/env python3
"""Names the tests that a change can break, for scripts/test --changed.

Prints texts to look for in test names, with commas between, or "everything".
A change counts if it is not on origin/master yet, committed or not. Files that
belong to one floor choose that floor's tests. Anything else in the game is
shared, so it chooses every test.
"""
import pathlib
import re
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
# What a floor's files and tests are called when it isn't the floor's own id.
OTHER_NAMES = {
    "amusement_park": ["pier"],
    "basement_deep": ["deep"],
    "basement_freight": ["freight"],
    "basement_garage": ["garage"],
    "basement_plant": ["plant"],
    "basement_subway": ["subway"],
    "basement_vault": ["vault"],
    "haunted_house": ["haunted"],
    "lobby": ["mezzanine"],
    "office": ["kitchen", "computers", "office_machines"],
    "mall": ["food_court", "food"],
    "moby_dick": ["moby"],
    "moon_base": ["moon"],
    "restaurant": ["rest"],
    "theater": ["kinema", "trick", "feature"],
    "tv_studio": ["tv"],
    "julius_caesar": ["rome"],
    "grand_library": ["lib"],
    "secret_lab": ["lab"],
    "jazz_club": ["jazz"],
    "yellow": ["liminal"], # The balloon on all six liminal floors.
}
# These run after any change, because every floor can break them.
ALWAYS = ["test_data", "test_shared", "test_sound.", "test_storeys"]
# Nothing in the game reads these.
IGNORED = re.compile(r"^(docs|tools|scripts/(?!test|common)|\.claude|\.github)/|\.(md|uid|import)$|^\.git")
# Floors all add lines here, and the tests that always run read them.
LISTS = {"data/building.json", "data/views.json"}
# Files here are named after the floor they belong to, or are in its folder.
OWNED = re.compile(r"^(floors|data|art|game/props|game/[a-z0-9_]+|tests)/")


def git(*args: str) -> list[str]:
    run = subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True, check=True)
    return run.stdout.splitlines()


def changed() -> set[str]:
    base = git("merge-base", "HEAD", "origin/master")[0]
    return {*git("diff", "--name-only", "--no-renames", base), *git("ls-files", "--others", "--exclude-standard")}


def owner(path: str, names: dict[str, str]) -> str | None:
    """The floor a file belongs to, by the first part of its path that says so."""
    if not OWNED.match(path):
        return None
    for part in pathlib.PurePosixPath(path).with_suffix("").parts:
        part = part.removeprefix("test_").removeprefix("loop_")
        for name in sorted(names, key=len, reverse=True):
            if part == name or part.startswith(name + "_"):
                return names[name]
    return None


def main() -> None:
    names = {floor.name: floor.name for floor in (ROOT / "floors").iterdir() if floor.is_dir()}
    # The finale is many floors, with one file of tests for each of its three sets.
    for name in [name for name in names if re.fullmatch(r"(inferno|purgatorio|paradiso)_\d", name)]:
        names[name] = names[name.split("_")[0]] = name.split("_")[0]
    for floor, others in OTHER_NAMES.items():
        names.update(dict.fromkeys(others, floor))
    texts = set(ALWAYS)
    for path in changed():
        if IGNORED.search(path):
            continue
        if path in LISTS:
            texts |= {"every_stop_is_reachable", "every_seat"}
            continue
        if re.match(r"^(game|tools|data|art/\w+)/finale|^tests/finale_suite", path) and not re.search("inferno|purgatorio|paradiso", path):
            texts |= {"_finale", "_inferno", "_purgatorio", "_paradiso"}
            continue
        floor = owner(path, names)
        if floor is None and re.match(r"^tests/test_\w+\.gd$", path) and path != "tests/test_suite.gd":
            texts.add(pathlib.PurePosixPath(path).stem + ".")
        elif floor is None:
            print("everything")
            return
        elif not any(list((ROOT / "tests").glob(f"test_{name}*.gd")) for name, of in names.items() if of == floor):
            print("everything") # Its tests go by a name that isn't in OTHER_NAMES.
            return
        else:
            texts |= {f"_{name}" for name, of in names.items() if of == floor}
    print(",".join(sorted(texts)))


if __name__ == "__main__":
    main()
