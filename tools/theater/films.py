#!/usr/bin/env python3
"""Turns the theater's public domain films into the format Godot plays.

  tools/theater/films.py SOURCES            SOURCES is a folder with the downloads below
  tools/theater/films.py SOURCES moon ...   Only these, made again

Each film becomes art/films/<id>.ogv (Ogg Theora, silent, 400x300) with one
still for every few seconds in art/films/<id>.jpg. data/theater/films.json gets
its length and how bright the picture is, twice a second, so that the light from
the screen can follow the film without reading pictures back while playing.

Soundtracks are always left out: old films are free, but later recordings on
the same downloads usually are not. Title cards, subtitles and credits that
somebody added to the downloads are cut out for the same reason. Needs ffmpeg.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
IA = "https://archive.org/details/"
# id: download, the parts to keep in seconds, frames a second, and what the game says about it.
FILMS = {
    "skyscrapers": ("sky.mp4", [(0.2, 4.1), (7.55, 228.2)], 15, "The Skyscrapers of New York", 1906, "F. A. Dobson",
                    IA + "TheSkyscrapersOfNewYork"),
    "subway": ("subway.mp4", [(0, 373)], 16, "Interior New York Subway", 1905, "G. W. Bitzer",
               IA + "new-york-city-subway-ride"),
    "haunted_house": ("haunted.mp4", [(5.3, 370)], 16, "The Haunted House", 1908, "Segundo de Chomón",
                      IA + "NawiedzonyDom1908ReSegundoDeChomon"),
    "moon": ("moon_bw.mp4", [(0, 761)], 15, "A Trip to the Moon", 1902, "Georges Méliès",
             IA + "a-trip-to-the-moon-le-voyage-dans-la-lune-1902"),
    "manhatta": ("manhatta.mpg", [(16.6, 581)], 16, "Manhatta", 1921, "Charles Sheeler and Paul Strand",
                 IA + "Manhatta_1921"),
    "usher": ("usher.mp4", [(8, 21), (34.5, 765)], 20, "The Fall of the House of Usher", 1928, "J. S. Watson and Melville Webber",
              IA + "Fall_of_the_House_of_Usher_1928_Watson"),
}
CROP = {"moon": "crop=470:360:6:0,"} # Black edges.
STILLS = 24 # In rows of eight, evenly spaced.


def run(*words):
    return subprocess.run(words, check=True, capture_output=True, text=True)


def convert(folder, name, again):
    source, parts, rate, title, year, maker, page = FILMS[name]
    film = ROOT / "art" / "films" / f"{name}.ogv"
    quality = "2" if name in ("manhatta", "moon") else "4"
    if again or not film.exists():
        keep = "+".join(f"gte(t,{start})*lt(t,{end})" for start, end in parts)
        made = film.with_name(f".{name}.ogv") # Moved into place whole, in case something is reading the old one.
        run("nice", "ffmpeg", "-v", "error", "-y", "-threads", "4", "-i", str(folder / source), "-an", "-vf",
            f"fps={rate},select='{keep}',setpts=N/{rate}/TB,{CROP.get(name, '')}"
            "hqdn3d=3:2:6:4,scale=400:300:flags=lanczos,setsar=1,hue=s=0,format=yuv420p",
            "-r", str(rate), "-c:v", "libtheora", "-q:v", quality, "-g", "48", str(made))
        made.replace(film)
    seconds = float(run("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(film)).stdout)
    run("ffmpeg", "-v", "error", "-y", "-i", str(film), "-vf",
        f"fps={STILLS / seconds:.6f},scale=160:120,tile=8x{STILLS // 8}", "-frames:v", "1", "-q:v", "4",
        str(film.with_suffix(".jpg")))
    stats = run("ffmpeg", "-i", str(film), "-vf", "fps=2,signalstats,metadata=print:key=lavfi.signalstats.YAVG",
                "-f", "null", "-").stderr
    light = "".join("0123456789"[min(int((float(y) - 16) / 22), 9) if float(y) > 16 else 0]
                    for y in re.findall(r"YAVG=([\d.]+)", stats))
    return name, {"title": title, "year": year, "maker": maker, "seconds": round(seconds, 1), "source": page, "light": light}


def main():
    folder, wanted = Path(sys.argv[1]), sys.argv[2:]
    films = dict(convert(folder, name, name in wanted) for name in FILMS)
    target = ROOT / "data" / "theater" / "films.json"
    target.write_text(json.dumps({"films": films}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


main()
