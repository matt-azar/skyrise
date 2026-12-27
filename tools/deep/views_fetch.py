#!/usr/bin/env python3
"""Fetches the skies, trees and rocks that views.py paints with, all from Poly Haven (CC0).
They go to ~/.cache/skyrise-tools/deep_views/ph, not into the project. About 400 MB."""
import json
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HOME = Path.home() / ".cache/skyrise-tools/deep_views/ph"
SKIES = ["kloppenheim_06", "kloofendal_48d_partly_cloudy", "evening_road_01", "belfast_sunset", "qwantani_dusk_2", "qwantani_moonrise"]
MODELS = ["jacaranda_tree", "tree_small_02", "fir_sapling_medium", "searsia_lucida", "grass_medium_02", "namaqualand_boulder_02", "rock_moss_set_01", "dead_tree_trunk_02"]


def ask(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "skyrise"})).read()


def fetch(job):
    url, path = job
    if path.exists() and path.stat().st_size: return
    path.parent.mkdir(parents=True, exist_ok=True); path.write_bytes(ask(url)); print(path.relative_to(HOME))


if __name__ == "__main__":
    jobs = [(f"https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/4k/{sky}_puresky_4k.hdr", HOME / f"hdr/{sky}_puresky.hdr") for sky in SKIES]
    for model in MODELS:
        blend = json.loads(ask(f"https://api.polyhaven.com/files/{model}"))["blend"]["1k"]["blend"]; jobs.append((blend["url"], HOME / f"blend/{model}/{model}.blend"))
        for name, part in blend["include"].items():
            if ".." not in name: jobs.append((part["url"], HOME / f"blend/{model}/{name}"))
    with ThreadPoolExecutor(8) as pool: list(pool.map(fetch, jobs))
