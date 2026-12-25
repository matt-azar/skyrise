#!/usr/bin/env python3
"""Cuts the Comet Diner's jukebox records, writes data/diner/juke.json, and makes the machine's sounds.

  tools/audio/diner_juke.py                 Make whatever is missing, and the data
  tools/audio/diner_juke.py comet_hop flip  Make these again

Fifteen sides are our own: diner_juke_songs.py has the tunes and diner_juke_band.py the band,
which plays CC0 samples. Five are other people's, CC0 or in the public domain in the United
States. docs/assets.csv has the pages they come from. Needs numpy, scipy, soundfile, ffmpeg and
py7zr. Real records of 1957 stay under copyright until 2067, so there are none.
"""
import json
import re
import sys
import urllib.request

import diner_juke_band as studio
from diner_juke_band import *
from diner_juke_songs import SONGS

OUT = ROOT / "art/sounds"
DATA = ROOT / "data/diner/juke.json"
FMA = "https://freemusicarchive.org/music/"
# Slot by slot: J is the side that sells and K is the other. (id, title, artist, company, label color, ink)
SIDES = [
    [("comet_hop", "Comet Hop", "The Tailfins", "Perihelion", "#c4202b", "#f6ead0"), ("route_57", "Route 57 Boogie", "The Tailfins", "Perihelion", "#c4202b", "#f6ead0")],
    [("one_more_song", "Stay for One More Song", "The Velveteens", "Moonglow", "#28406e", "#dfe8f4"), ("shoo_da_loo", "Shoo-Da-Loo", "The Velveteens", "Moonglow", "#28406e", "#dfe8f4")],
    [("ten_cents", "Ten Cents a Tune", "Dutch Haverkamp, Piano", "Nickel", "#d9a12b", "#2a1a10"), ("saloon", "Saloon Spitoon", "John Bartmann", "Nickel", "#d9a12b", "#2a1a10")],
    [("blue_plate", "Blue Plate Special", "Big Lester Quill", "Honker", "#1f6b52", "#f3e7c6"), ("after_the_dishes", "After the Dishes", "Big Lester Quill", "Honker", "#1f6b52", "#f3e7c6")],
    [("cha_cha_lot", "Cha-Cha in the Parking Lot", "Rafael Lindo and His Orchestra", "Papaya", "#e0662a", "#fff2d8"), ("gypsy", "Gypsy Doo Wop", "John Bartmann", "Papaya", "#e0662a", "#fff2d8")],
    [("last_space", "Last Space in the Back Row", "Johnny Orrin and Choir", "Lantern", "#5a2a4c", "#f2d9e4"), ("two_forks", "Two Forks", "The Orrin Trio", "Lantern", "#5a2a4c", "#f2d9e4")],
    [("satellite", "Satellite, Satellite", "The Beepers", "Apogee", "#3a3f46", "#8ff0e6"), ("slow_orbit", "Slow Orbit", "Vera Lisle, Theremin", "Apogee", "#3a3f46", "#8ff0e6")],
    [("undertow", "Undertow", "The Sandbars", "Longshore", "#1c7f8c", "#f4efda"), ("ghost_surf", "Ghost Surf Rock", "Loyalty Freak Music", "Longshore", "#1c7f8c", "#f4efda")],
    [("turkey", "Turkey in the Straw", "United States Air Force Band", "Service", "#39507f", "#f0ead6"), ("wagon", "Back on the Wagon", "John Bartmann", "Service", "#39507f", "#f0ead6")],
    [("main_street", "Slow Walk Down Main", "Big Lester Quill", "Honker", "#1f6b52", "#f3e7c6"), ("knee_slap", "Knee Slap", "Sonny Bascombe", "Honker", "#1f6b52", "#f3e7c6")],
]
OLD = "highpass=f=70,equalizer=f=180:t=q:w=0.8:g=2,equalizer=f=3000:t=q:w=1:g=-1.5,acompressor=threshold=-20dB:ratio=2.5:attack=15:release=220,lowpass=f=8200"
# id: (address, start, end, fade in, fade out)
FOUND = {
    "saloon": (FMA + "John_Bartmann/western-skies/saloon-spitoon/", 0, 93.4, 0.02, 0.6),
    "gypsy": (FMA + "John_Bartmann/picnic-on-the-seine-euro-vacation-sounds/gypsy-doo-wop/", 0, 114, 0.02, 0.8),
    "ghost_surf": (FMA + "Loyalty_Freak_Music/WITCHY_BATTY_SPOOKY_HALLOWEEN_IN_SEPTEMBER_/Ghost_Surf_Rock/", 0, 143, 0.02, 9),
    "wagon": (FMA + "John_Bartmann/western-skies/back-on-the-wagon/", 0, 119, 0.02, 0.8),
    "turkey": ("https://archive.org/download/TurkeyInTheStraw/turkey_in_the_straw.mp3", 0, 108.4, 0.02, 0.5),
}


# Putting a song on a record

def treat(name, x, effect, song):
    if effect == "slap":
        return wet(slapback(amplifier(x, 2.2)), SPRING, 0.10)
    if effect == "amp":
        return wet(amplifier(x, 1.3), ROOM, 0.2)
    if effect == "deep":
        return wet(slapback(amplifier(x, 1.7, 0.18, 6.4), 0.09, 0.2), SPRING, 0.42)
    if effect == "tremolo":
        return wet(amplifier(x, 1.1, 0.4, 5.2), PLATE, 0.2)
    if effect == "shiver":  # In time: four trembles to a beat.
        return wet(amplifier(x, 2.6, 0.62, song.tempo / 60 * 4), SPRING, 0.12)
    echo = {"voices": 0.42, "singer": 0.36, "second": 0.3, "low": 0.16, "sax": 0.24, "saxes": 0.3, "bells": 0.34, "theremin": 0.5, "drums": 0.0, "cymbals": 0.0, "bass": 0.0,
            "beep": 0.25, "claps": 0.3, "bell": 0.2}.get(name, 0.12)
    x = wet(x, ROOM, 0.12 if name == "bass" else 0.3)
    return wet(slapback(x, 0.12, 0.16) if name in ("singer", "sax") else x, PLATE, echo) if echo else x


def cut(name):
    studio.dice = np.random.default_rng(sum(ord(c) * (i + 3) for i, c in enumerate(name)))
    song, levels, effects = SONGS[name]()
    strips = {}
    for part, x in song.parts.items():
        strips[part] = to_level(treat(part, x, effects.get(part, ""), song), levels[part])
    # The band makes room for whoever is in front.
    front = sum((strips[p] for p in ("lead", "sax", "singer", "bells", "theremin", "right") if p in strips), np.zeros(song.size))
    n = RATE // 50
    level = np.sqrt(np.mean(front[: len(front) // n * n].reshape(-1, n) ** 2, axis=1) + 1e-12)
    duck = 1 - 0.2 * np.clip(np.interp(np.arange(len(front)), np.arange(len(level)) * n, np.convolve(level, np.ones(9) / 9, "same")) / 0.12, 0, 1)
    x = sum(y if y is front else y * (duck if p in ("saxes", "voices", "rhythm", "piano", "cymbals") else 1.0) for p, y in strips.items())
    x = wet(x, ROOM, 0.05)
    x = tape(x)
    x[-int(1.2 * RATE):] *= np.linspace(1, 0, int(1.2 * RATE)) ** 1.5
    press(OUT / f"diner_juke_{name}.ogg", x)
    return strips


def download(address):
    path = CACHE / "found" / re.sub(r"\W+", "_", address)[-90:]
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        get = lambda url: urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "skyrise-assets/1.0"}), timeout=200).read()
        if address.startswith(FMA):
            address = re.search(r'"playbackUrl":"([^"]+)"', get(address).decode().replace("&quot;", '"'))[1].replace("\\/", "/")
        path.write_bytes(get(address))
    return path


def cut_found(name):
    address, start, end, fade_in, fade_out = FOUND[name]
    raw = subprocess.run(["ffmpeg", "-nostdin", "-v", "quiet", "-ss", str(start), "-to", str(end), "-i", str(download(address)), "-af", OLD, "-ac", "1",
                          "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float)
    x[:int(fade_in * RATE)] *= np.linspace(0, 1, int(fade_in * RATE))
    x[-int(fade_out * RATE):] *= np.cos(np.linspace(0, np.pi / 2, int(fade_out * RATE))) ** 1.5
    x = np.concatenate([np.zeros(int(0.3 * RATE)), x])
    press(OUT / f"diner_juke_{name}.ogg", x + band(dice.normal(0, 1, len(x)), 500, 7000) * 0.0012)


def write_data():
    slots = []
    for sides in SIDES:
        slot = []
        for id, title, artist, company, color, ink in sides:
            side = {"id": id, "title": title, "artist": artist, "company": company, "color": color, "ink": ink}
            if id in SONGS:
                song = timings(id)
                side.update({"dance": song.dance, "tempo": song.tempo, "first": song.lead, "swing": song.swing, "bar": song.bar, "beats": song.beats,
                             "sections": [[name, start] for name, start, _ in song.sections], "chords": " ".join(c for _, _, chords in song.sections for c in chords)})
            slot.append(side)
        slots.append(slot)
    text = json.dumps({"slots": "SLOTS"}, indent=2)
    lines = ",\n".join("    [\n" + ",\n".join("      " + json.dumps(side, ensure_ascii=False) for side in slot) + "\n    ]" for slot in slots)
    old = json.loads(DATA.read_text()) if DATA.exists() else {}
    rest = "".join(f',\n  {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}' for k, v in old.items() if k != "slots")
    DATA.write_text(text.replace('"SLOTS"', "[\n" + lines + "\n  ]")[:-2] + rest + "\n}\n")


def timings(id):
    """The song's form, without playing it."""
    keep = studio.dice
    song = SONGS[id]()[0]
    studio.dice = keep
    return song


# The machine. Each returns a sound.

def tick(low, high, fade, seconds=0.2):
    n = int(seconds * RATE)
    return band(dice.normal(0, 1, n), low, high) * np.exp(-np.arange(n) / RATE / fade)


def note(pitch, seconds, fade, up=1.0):
    t = np.arange(int(seconds * RATE)) / RATE
    return np.sin(2 * np.pi * pitch * (t + (up - 1) * t ** 2)) * np.exp(-t / fade)


def lay(seconds, *placed):
    out = np.zeros(int(seconds * RATE))
    for start, x, loud in placed:
        i = int(start * RATE)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n] * loud
    return out


def motor(seconds, pitch):
    t = np.arange(int(seconds * RATE)) / RATE
    x = np.sin(2 * np.pi * pitch * t) * 0.3 + band(np.sign(np.sin(2 * np.pi * pitch / 2 * t)), 120, 900) * 0.18 + band(dice.normal(0, 1, len(t)), 250, 1700) * 0.12
    return ends(x, 0.1, 0.15)


def juke_key():
    return lay(0.25, (0, tick(900, 5000, 0.006), 0.8), (0.0, note(420, 0.1, 0.012), 0.4), (0.07, tick(500, 3500, 0.008), 0.45))


def juke_accept():
    """The selection drops in: a relay, and one small bell."""
    return lay(1.0, (0, tick(300, 2600, 0.02), 0.8), (0.1, tick(700, 4500, 0.01), 0.7), (0.16, note(1568, 0.8, 0.22), 0.25), (0.16, note(4310, 0.4, 0.08), 0.08))


def juke_coin():
    ring = lambda f: note(f, 0.25, 0.05) + 0.6 * note(f * 1.51, 0.25, 0.035) + 0.4 * note(f * 2.33, 0.25, 0.02)
    return lay(1.4, (0, ring(3900), 0.4), (0.13, ring(4300), 0.35), (0.2, ring(3700), 0.4), (0.33, ring(4100), 0.3), (0.52, tick(300, 2500, 0.02), 0.7), (0.62, note(1760, 0.7, 0.2), 0.3), (0.7, ring(3300), 0.3))


def juke_carriage():
    """The carriage running along its rail, over the joint between every two records."""
    return motor(3.2, 96) + lay(3.2, *[(0.12 + i * 0.1, tick(1100, 5200, 0.006, 0.05), dice.uniform(0.2, 0.35)) for i in range(30)])


def juke_lift():
    return lay(1.6, (0, tick(400, 3000, 0.02), 0.7), (0.05, motor(1.0, 128), 0.8), (1.02, note(610, 0.3, 0.05) + tick(800, 4000, 0.015, 0.3), 0.6), (1.1, tick(150, 1400, 0.04), 0.7))


def juke_clamp():
    return lay(0.6, (0, tick(200, 1800, 0.03), 1.0), (0, note(240, 0.3, 0.05), 0.5), (0.12, note(1180, 0.3, 0.06), 0.25))


def juke_needle():
    crackle = band((dice.random(int(1.6 * RATE)) > 0.9994) * dice.uniform(-1, 1, int(1.6 * RATE)), 700, 7000) * 3 + band(dice.normal(0, 1, int(1.6 * RATE)), 700, 6000) * 0.05
    return lay(1.8, (0, note(70, 0.3, 0.06), 0.9), (0, tick(200, 2500, 0.02), 0.5), (0.05, ends(crackle, 0.05, 0.6), 0.6))


def juke_reject():
    t = np.arange(int(0.7 * RATE)) / RATE
    slow = np.sin(2 * np.pi * np.cumsum(170 * np.exp(-t * 2.4)) / RATE) * np.exp(-t * 3)
    return lay(1.0, (0, tick(300, 3500, 0.03), 1.0), (0.02, slow, 0.6), (0.55, tick(150, 900, 0.05), 0.5))


def juke_flip():
    return lay(0.35, (0, tick(1800, 7500, 0.02), 0.45), (0.08, tick(700, 4000, 0.02), 0.9), (0.08, note(980, 0.2, 0.03), 0.2))


def juke_step():
    """A leather sole on maple."""
    return lay(0.35, (0, note(150, 0.15, 0.02), 0.9), (0, tick(250, 1900, 0.018), 0.8), (0.035, tick(900, 4500, 0.01), 0.25))


def juke_clap():
    return wet(hit("clap", 1.0, 2), ROOM, 0.5)[: int(0.6 * RATE)]


def juke_slap():
    return lay(0.35, (0, tick(350, 2600, 0.02), 1.0), (0, note(190, 0.12, 0.018), 0.6))


def juke_miss():
    return lay(0.4, (0, tick(300, 1500, 0.05), 0.7))


def juke_bass():
    """An open A. The game shifts it to whatever chord the record is on."""
    return wet(slap_bass(33, 1.6, 1.0, 0.3), ROOM, 0.3)


def strum(*notes):
    x = np.zeros(int(2.6 * RATE))
    for k, n in enumerate(notes):
        y = guitar(n, 2.4, 0.8)
        i = int(k * 0.016 * RATE)
        x[i: i + len(y)] += y[: len(x) - i]
    return wet(slapback(amplifier(x, 1.8, 0.2, 5.5)), SPRING, 0.2)


def juke_guitar():
    return strum(45, 52, 57, 61, 64, 67)


def juke_guitar_minor():
    return strum(45, 52, 57, 60, 64, 67)


def juke_guitar_lick():
    x = np.zeros(int(2.4 * RATE))
    for k, n in enumerate((69, 72, 73, 76, 79, 76, 73, 69)):
        y = lead(n, 0.26 if k < 7 else 0.9)
        i = int(k * 0.15 * RATE)
        x[i: i + len(y)] += y[: len(x) - i]
    return wet(slapback(amplifier(x, 2.2)), SPRING, 0.15)


def lead(n, seconds):
    return guitar(n, seconds, 0.9, 0.0, 0.3 if seconds > 0.5 else 0.0)


def juke_kick():
    return hit("kick", 1.0)[: int(0.8 * RATE)]


def juke_snare():
    return hit("crack", 1.0)[: int(0.9 * RATE)]


def juke_tom():
    return hit("tom", 1.0)


def juke_floor_tom():
    return hit("floor", 1.0)


def juke_hat():
    return hit("hat", 1.0)[: int(0.4 * RATE)]


def juke_ride():
    return hit("ride", 1.0)[: int(2.4 * RATE)]


def juke_mic():
    """A knock on the microphone, and the hall answering."""
    x = lay(0.5, (0, note(130, 0.3, 0.03), 1.0), (0, tick(200, 1500, 0.02), 0.6), (0.22, note(130, 0.2, 0.03), 0.8), (0.22, tick(200, 1500, 0.02), 0.5))
    return wet(np.concatenate([x, np.zeros(RATE)]), PLATE, 0.8)


MACHINE = {name[5:]: made for name, made in list(globals().items()) if name.startswith("juke_")}
QUIET = {"carriage": 0.4, "key": 0.5, "flip": 0.4, "step": 0.55, "miss": 0.4}


def main():
    wanted = sys.argv[1:]
    needed = lambda name: name in wanted if wanted else not (OUT / f"diner_juke_{name}.ogg").exists()
    gather()
    for name in SONGS:
        if needed(name):
            cut(name)
            print("cut", name, flush=True)
    for name in FOUND:
        if needed(name):
            cut_found(name)
            print("found", name, flush=True)
    for name, made in MACHINE.items():
        if needed(name):
            studio.dice = np.random.default_rng(len(name))
            x = made()
            x = ends(x / np.max(np.abs(x)) * QUIET.get(name, 0.7), 0.0005, 0.02)
            subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "2",
                            str(OUT / f"diner_juke_{name}.ogg")], input=x.astype(np.float32).tobytes(), check=True)
    if not wanted or "data" in wanted:
        write_data()


if __name__ == "__main__":
    main()
