#!/usr/bin/env python3
"""Turns the drive-in's public domain films into the format Godot plays.

  tools/diner/films.py SOURCES              SOURCES is a folder with the downloads below
  tools/diner/films.py SOURCES sputnik ...  Only these, made again

Each film becomes art/films/diner_<id>.ogv: Ogg Theora with its own sound, 480x360 or 400x300,
24 frames a second. data/diner/films.json gets its length and how bright the picture is, twice a second,
and its color once a second,
so that the light on the lot can follow the film without reading pictures back while it plays.
Long films are cut to their best reels, to keep all of them under 70 MB. Needs ffmpeg.

Rights, checked on December 24, 2026. A work published in the United States before 1964 needed a
renewal in its 28th year. "Not renewed" below means that no renewal was found under its title: for
1935 in the Catalog of Copyright Entries, Motion Pictures, 1961 to 1964, and for the 1950s in the
Copyright Office's own records (publicrecords.copyright.gov), where the numbers start with RE.
  Duck and Cover is free, but its song by Leo Corday and Leon Carr was renewed (RE0000016414). The
  song opens and closes the film, so only the middle is kept, and its title card is silent.
  Left out: Robot Monster and its trailer (renewed, RE0000107158), several other ComiColor cartoons
  (renewed 1961 and 1962), "Let's All Go to the Lobby" (Filmack still claims it), and every
  old snack bar film found, because nobody knows who made them or when.
"""
import json
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
IA = "https://archive.org/details/"
FILM = "fieldmatch=combmatch=full,yadif=deint=interlaced,decimate" # Television's 30 frames back to film's 24
DOUBLES = "decimate" # The same, where every fifth picture is only a repeat
# id: download, the parts to keep in seconds, filters, quality, and what the game says about it.
FILMS = {
    "sputnik": ("sputnik.mp4", [(6.4, 53.0)], "crop=1440:1080", 5, "New Moon", 1957, "Universal Newsreel", "newsreel",
                "un-un-v30-r82-s1-2", "Public domain in the US: Universal gave its newsreels to the nation, which put them in the public domain"),
    "phantom": ("phantom_trailer2.mp4", [(0, 97.8)], DOUBLES, 4, "Phantom from Space: Coming Soon", 1953, "W. Lee Wilder", "trailer",
                "PhantomFromSpace-Trailer", "Public domain in the US (published 1953, trailer for LP2564, not renewed)"),
    "destination": ("destination.mpeg", [(0, 426.4), (684.0, 816.0)], FILM, 4, "Destination Earth", 1956, "Carl Urbano for John Sutherland", "cartoon",
                    "Destinat1956", "Public domain in the US (published 1956, not renewed; Prelinger Archives)"),
    "balloon": ("balloon.mp4", [(0, 421.5)], DOUBLES, 4, "Balloon Land", 1935, "Ub Iwerks", "cartoon",
                "UBIwerksComiColorCartoonBalloonLand1935", "Public domain in the US (published 1935, not renewed)"),
    "duck": ("duck.mp4", [(48.6, 61.5), (86.1, 255.1)], DOUBLES, 4, "Duck and Cover", 1951, "Federal Civil Defense Administration", "short",
             "DuckandC1951", "Public domain in the US (official film of the US Civil Defense Administration, 1951, not renewed), without its song"),
    "design": ("design.mp4", [(0, 57.3), (171.9, 316.5), (470.5, 555.8)], DOUBLES, 4, "Design for Dreaming", 1956, "MPO Productions", "short",
               "Designfo1956", "Public domain in the US (published 1956, MP7798 not renewed; Prelinger Archives)"),
    "killers": ("killers.mp4", [(100.7, 237.5), (2066.2, 2250.9), (2390.3, 2537.1), (4025.5, 4192.1)], "null", 4, "Killers from Space", 1954,
                "W. Lee Wilder", "feature", "KillersFromSpace", "Public domain in the US (published 1954, LP3543 not renewed)"),
}
# More filters for one film: cropping, blacks that the download left gray, and grain that costs too much room.
MORE = {
    "phantom": "colorlevels=rimin=0.27:gimin=0.27:bimin=0.27,", "killers": "colorlevels=rimin=0.1:gimin=0.1:bimin=0.1:rimax=0.86:gimax=0.86:bimax=0.86,",
    "duck": "crop=iw*0.91:ih*0.91:0:ih*0.09,", "balloon": "hqdn3d=7:6:14:12,", "destination": "crop=iw*0.98:ih*0.98,hqdn3d=9:8:16:14,",
    "design": "hqdn3d=3:3:9:8,",
}
RATES = {"balloon": "200k", "destination": "200k", "killers": "180k"} # Bits a second for the longest, instead of a quality
SILENT = {"duck": [0]} # Parts whose sound is left out
SMALL = {"balloon", "destination"} # 400x300


def run(*words):
    done = subprocess.run(words, capture_output=True, text=True)
    if done.returncode:
        sys.exit(done.stderr[-1500:])
    return done


def convert(folder, name, again):
    source, parts, clean, quality, title, year, maker, kind, page, rights = FILMS[name]
    film = ROOT / "art" / "films" / f"diner_{name}.ogv"
    if again or not film.exists():
        inputs, graph = [], []
        for i, (start, end) in enumerate(parts): # Each part is a file of its own, so that long films needn't be read through.
            inputs += ["-ss", f"{start}", "-t", f"{end - start:.3f}", "-i", str(folder / source)]
            graph.append(f"[{i}:v]{clean},{MORE.get(name, '')}fps=24,scale={'400:300' if name in SMALL else '480:360'}:flags=lanczos,setsar=1,format=yuv420p,setpts=PTS-STARTPTS[v{i}]")
            graph.append(f"[{i}:a]aresample=22050,aformat=channel_layouts=mono,{'volume=0,' if i in SILENT.get(name, []) else ''}afade=in:d=0.12,afade=out:st={end - start - 0.15:.2f}:d=0.15,"
                         f"apad=whole_dur={end - start:.3f},atrim=0:{end - start:.3f},asetpts=PTS-STARTPTS[a{i}]")
        graph.append("".join(f"[v{i}][a{i}]" for i in range(len(parts))) + f"concat=n={len(parts)}:v=1:a=1[v][b]")
        graph.append("[v]hqdn3d=2.5:2:5:4[w]")
        graph.append("[b]highpass=f=80,loudnorm=I=-17:TP=-1.5:LRA=9,aresample=22050[a]")
        made = film.with_name(f".{name}.ogv") # Moved into place whole, in case something is reading the old one.
        clean = folder / f"{name}_clean.mkv" # Without loss, to read twice.
        run("nice", "ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", ";".join(graph), "-map", "[w]", "-map", "[a]",
            "-c:v", "ffv1", "-c:a", "flac", str(clean))
        words = ["nice", "ffmpeg", "-v", "error", "-y", "-i", str(clean), "-c:v", "libtheora"]
        sound = ["-c:a", "libvorbis", "-q:a", "1"]
        if name in RATES: # The first time is to see where the bits are needed.
            if name == "destination": # Two passes fail on this one.
                run(*words, "-b:v", RATES[name], "-g", "144", *sound, str(made))
            else:
                log = ["-b:v", RATES[name], "-g", "144", "-passlogfile", str(folder / name)]
                run(*words, *log, "-pass", "1", "-an", "-f", "null", "-")
                run(*words, *log, "-pass", "2", *sound, str(made))
        else:
            run(*words, "-q:v", str(quality), "-g", "96", *sound, str(made))
        clean.unlink()
        made.replace(film)
    seconds = float(run("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(film)).stdout)
    print(name, round(seconds, 1), round(film.stat().st_size / 1e6, 1), "MB", flush=True)
    return name, {"title": title, "year": year, "maker": maker, "kind": kind, "seconds": round(seconds - 0.1, 1),
                  "source": IA + page, "rights": rights, "light": brightness(film), "tones": tones(film)}


def brightness(film):
    stats = run("nice", "ffmpeg", "-threads", "2", "-i", str(film), "-an", "-vf",
                "fps=2,signalstats,metadata=print:key=lavfi.signalstats.YAVG", "-f", "null", "-").stderr
    return "".join(str(min(max(int((float(y) - 14) / 16), 0), 9)) for y in re.findall(r"YAVG=([\d.]+)", stats))


def tones(film):
    """The color of the light once a second, as three letters each: the picture's average, made as bright as it goes."""
    done = subprocess.run(["nice", "ffmpeg", "-v", "error", "-threads", "2", "-i", str(film), "-an", "-vf", "fps=1,scale=1:1:flags=area,format=rgb24",
                           "-f", "rawvideo", "-"], check=True, capture_output=True).stdout
    result = ""
    for i in range(0, len(done), 3):
        color = [value + 24 for value in done[i:i + 3]] # Dark pictures are gray.
        result += "".join("%x" % round(value / max(color) * 15) for value in color)
    return result


def main():
    folder, wanted = Path(sys.argv[1]), sys.argv[2:]
    with ThreadPoolExecutor(3) as pool:
        films = dict(pool.map(lambda name: convert(folder, name, name in wanted), FILMS))
    target = ROOT / "data" / "diner" / "films.json"
    target.write_text(json.dumps({"films": films}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
