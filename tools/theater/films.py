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

  tools/theater/films.py SOURCES bat_whispers

makes a feature, with its own 1930 sound. That file is too big for the
repository: it is written to SOURCES, uploaded to a release by hand and ordered
from inside the game (game/theater/feature.gd). Without its name on the command
line, its entry in films.json is left as it is.
"""
import hashlib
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
# id: download, seconds to keep, the finished file, and what the game says about it.
FEATURES = {
    "bat_whispers": ("bat.mp4", 5093, "the_bat_whispers.ogv", "The Bat Whispers", 1930, "Roland West",
                     IA + "THEBATWHISPERSstanard35mmVersion"),
}
RELEASE = "https://github.com/matt-azar/skyrise/releases/download/films-1/"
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
    return name, {"title": title, "year": year, "maker": maker, "seconds": round(seconds, 1), "source": page,
                  "light": brightness(film)}


def brightness(film, least=0, step=22):
    stats = run("nice", "ffmpeg", "-threads", "4", "-i", str(film), "-an", "-vf",
                "fps=2,signalstats,metadata=print:key=lavfi.signalstats.YAVG", "-f", "null", "-").stderr
    return "".join(str(min(least + max(int((float(y) - 16) / step), 0), 9)) for y in re.findall(r"YAVG=([\d.]+)", stats))


def make_feature(folder, name):
    """The download is video at 29.97 frames a second with every fifth frame a repeat, which decimate drops.
    Theora is slow to write and uses one processor, so four parts are made at once, each starting on a whole
    group of five frames, and joined without converting them again."""
    source, seconds, file, title, year, maker, page = FEATURES[name]
    film = folder / file
    if not film.exists():
        groups = round(seconds * 30000 / 1001 / 5 / 4)
        parts = [folder / f"{name}_{i}.ogv" for i in range(4)]
        jobs = []
        for i, part in enumerate(parts):
            start = max(0.0, (groups * 5 * i - 0.5) * 1001 / 30000)
            jobs.append(subprocess.Popen(
                ["nice", "-n", "15", "ffmpeg", "-v", "error", "-y", "-threads", "1", "-ss", f"{start:.6f}", "-i",
                 str(folder / source), "-an", "-vf", "decimate=cycle=5,crop=704:528:8:6,hqdn3d=1.5:1.5:3:3,"
                 "scale=640:480:flags=lanczos,setsar=1,hue=s=0,format=yuv420p", "-frames:v", str(groups * 4),
                 "-c:v", "libtheora", "-q:v", "6", "-g", "96", str(part)]))
        if any([job.wait() for job in jobs]):
            sys.exit("The film could not be converted.")
        listed, sound = folder / f"{name}.txt", folder / f"{name}.ogg"
        listed.write_text("".join(f"file '{part.name}'\n" for part in parts))
        # The old sound is quiet: a hum filter, then a little more level.
        run("nice", "ffmpeg", "-v", "error", "-y", "-t", f"{groups * 20 * 1001 / 30000:.3f}", "-i", str(folder / source), "-vn",
            "-af", "highpass=f=60,acompressor=threshold=0.06:ratio=2:attack=20:release=300:makeup=3.2,"
            "alimiter=limit=0.89:level=false", "-ac", "1", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "3", str(sound))
        run("ffmpeg", "-v", "error", "-y", "-f", "concat", "-i", str(listed), "-i", str(sound), "-map", "0:v", "-map", "1:a",
            "-c", "copy", str(film))
    length = float(run("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(film)).stdout)
    with film.open("rb") as data:
        digest = hashlib.file_digest(data, "sha256").hexdigest()
    return {"title": title, "year": year, "maker": maker, "seconds": round(length - 0.2, 1), "source": page,
            "file": file, "url": RELEASE + file, "bytes": film.stat().st_size, "sha256": digest, "light": brightness(film, 1, 12)}  # A dark film: at 0 the screen would go out.


def main():
    folder, wanted = Path(sys.argv[1]), sys.argv[2:]
    target = ROOT / "data" / "theater" / "films.json"
    films = json.loads(target.read_text(encoding="utf-8"))["films"] if target.exists() else {}
    if not wanted or set(wanted) - set(FEATURES):
        films.update(convert(folder, name, name in wanted) for name in FILMS)
    for name in FEATURES:
        if name in wanted:
            films[name] = make_feature(folder, name)
    target.write_text(json.dumps({"films": films}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


main()
