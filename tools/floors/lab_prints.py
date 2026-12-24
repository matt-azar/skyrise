"""What hangs on the secret lab's walls: real posters and photographs, clocks, notices and signs.

Everything is in HUNG, one line each, so moving a thing means changing its wall or the place
along it. The pictures come from tools/assets/lab_prints.py, and the small things from
tools/assets/lab_prints_made.py.
"""
from lab_kit import *

KEEP, SPARE = True, False # Whether it must stay when the walls fill up. A SPARE one can go.

# The side of each wall that a room shows: which way it faces, and where its face is.
# "north" is a room's north wall, which faces south, and so on.
SOUTHWARD, NORTHWARD, EASTWARD, WESTWARD = 0, 180, 90, 270
WALLS = {
	"office north": (SOUTHWARD, 1.4), "office south": (NORTHWARD, 7.2), "office east": (WESTWARD, 4.4), "office west": (EASTWARD, -4.4),
	"airlock west": (EASTWARD, -9.4), "airlock south": (NORTHWARD, 7.2), "airlock east": (WESTWARD, -4.6),
	"passage north": (SOUTHWARD, -2.1), "passage south": (NORTHWARD, 1.2), "passage west end": (EASTWARD, -19.85), "passage east end": (WESTWARD, 19.85),
	"west passage inner end": (WESTWARD, -2.1), "east passage inner end": (EASTWARD, 2.1),
	"hangar south": (NORTHWARD, -2.3), "hangar west": (EASTWARD, -19.85), "hangar east": (WESTWARD, 3.9),
	"physics south": (NORTHWARD, -2.3), "physics west": (EASTWARD, 4.1), "physics east": (WESTWARD, 19.85), "physics north": (SOUTHWARD, -7.9),
	"centrifuge west": (EASTWARD, 4.1), "centrifuge north": (SOUTHWARD, -14.85), "centrifuge east": (WESTWARD, 12.4), "centrifuge south": (NORTHWARD, -8.1),
	"cell west": (EASTWARD, 12.6), "cell east": (WESTWARD, 19.85), "cell south": (NORTHWARD, -8.1),
	"signals north": (SOUTHWARD, 1.4), "signals east": (WESTWARD, -9.6), "signals west": (EASTWARD, -19.85), "signals south": (NORTHWARD, 9.2),
	"crates north": (SOUTHWARD, 9.4), "crates west": (EASTWARD, -19.85), "crates east": (WESTWARD, -9.6), "crates south": (NORTHWARD, 14.85),
	"briefing north": (SOUTHWARD, 7.4), "briefing east": (WESTWARD, -1.6), "briefing west": (EASTWARD, -9.4), "briefing south": (NORTHWARD, 14.85),
	"observation north": (SOUTHWARD, 7.4), "observation south": (NORTHWARD, 10.2),
	"interview west": (EASTWARD, -1.4), "interview south": (NORTHWARD, 14.85), "interview east": (WESTWARD, 4.4),
	"colonel west": (EASTWARD, 4.6), "colonel south": (NORTHWARD, 14.85), "colonel east": (WESTWARD, 8.9),
	"canteen west": (EASTWARD, 4.6), "canteen east": (WESTWARD, 8.9), "canteen south": (NORTHWARD, 7.2),
	"life north": (SOUTHWARD, 1.4), "life west": (EASTWARD, 9.1), "life east": (WESTWARD, 19.85), "life south": (NORTHWARD, 8.9),
	"specimens west": (EASTWARD, 9.1), "specimens east": (WESTWARD, 19.85), "specimens south": (NORTHWARD, 14.85), "specimens north": (SOUTHWARD, 9.1),
}

# Wall, place along it (x on north and south walls, z on the others), what, KEEP or SPARE, and then
# any of y (the middle's height), tilt, fixing, enlarge and behind.
# Posters are 0.5 to 0.65 m wide and framed photographs 0.65 to 0.8.
POSTER, PHOTO, CLOCK, SIGN, BOARD, CALENDAR, BOTTLE = "lab_prints_poster", "lab_prints_poster", "lab_prints_clock", "lab_prints_sign", "lab_prints_board", "lab_prints_calendar", "lab_prints_extinguisher"
HUNG = [
	# Office. Only posters that a dull office might own.
	("office north", 2.7, POSTER, "swivel", KEEP, {}),
	("office east", 5.4, POSTER, "tilted", SPARE, {"fixing": "tape"}),
	("office south", 0.0, CLOCK, None, KEEP, {"y": 2.3}),
	("office east", 2.3, CALENDAR, None, KEEP, {}),
	# Airlock
	("airlock south", -7.0, POSTER, "unauthorized", KEEP, {}),
	("airlock west", 5.6, POSTER, "ventilation", SPARE, {}),
	("airlock west", 2.0, SIGN, "visitor", SPARE, {}),
	# West passage
	("passage south", -17.3, POSTER, "key", KEEP, {"y": 1.72, "enlarge": 1.25, "behind": "The key is under\nthe other poster."}),
	("passage south", -10.6, POSTER, "silence", KEEP, {}),
	("passage south", -3.3, BOARD, None, KEEP, {"y": 1.5}),
	("passage north", -15.2, PHOTO, "avrocar_top", KEEP, {"enlarge": 1.25}),
	("passage north", -4.6, POSTER, "owl", KEEP, {"fixing": "tape", "tilt": -4.0}),
	("passage west end", -0.45, CLOCK, None, KEEP, {"y": 2.3}),
	# East passage
	("passage north", 5.6, PHOTO, "avrocar_shop", KEEP, {"enlarge": 1.25}),
	("passage north", 9.0, PHOTO, "v173", KEEP, {"enlarge": 1.25, "tilt": 3.0}),
	("passage north", 17.0, POSTER, "running", KEEP, {}),
	("passage south", 10.4, POSTER, "warning", KEEP, {"fixing": "tape"}),
	("passage south", 16.6, POSTER, "survival", SPARE, {}),
	("passage east end", -0.45, POSTER, "shelter", KEEP, {}),
	("passage south", 4.4, BOTTLE, None, KEEP, {"y": 1.15}),
	("passage north", 11.0, CLOCK, None, KEEP, {"y": 2.4}),
	# Hangar
	("hangar south", -15.6, POSTER, "eyes", KEEP, {"y": 1.6}),
	("hangar south", -4.6, POSTER, "ladders", SPARE, {"y": 1.6}),
	("hangar west", -6.0, PHOTO, "launch", SPARE, {"enlarge": 1.25, "y": 1.6}),
	("hangar east", -7.2, POSTER, "guard", KEEP, {}),
	("hangar south", -12.1, SIGN, "field", KEEP, {}),
	("hangar south", -2.6, CLOCK, None, KEEP, {"y": 2.7}),
	("hangar west", -3.6, BOTTLE, None, KEEP, {"y": 1.15}),
	# Physics
	("physics south", 7.2, PHOTO, "vanes", KEEP, {"enlarge": 1.25}),
	("physics south", 15.4, PHOTO, "compressor", SPARE, {"enlarge": 1.25, "tilt": -2.5}),
	("physics west", -6.2, POSTER, "switch", KEEP, {}),
	("physics north", 12.5, POSTER, "ground", SPARE, {}),
	("physics north", 9.2, SIGN, "voltage", SPARE, {}),
	("physics south", 10.6, CLOCK, None, KEEP, {"y": 2.6}),
	# Centrifuge and test cell
	("centrifuge west", -11.5, PHOTO, "centrifuge", KEEP, {"enlarge": 1.25}),
	("centrifuge east", -11.5, PHOTO, "gimbals", SPARE, {"enlarge": 1.25, "tilt": 2.0}),
	("centrifuge south", 9.1, SIGN, "return", SPARE, {}),
	("cell west", -11.5, POSTER, "goggles", KEEP, {}),
	("cell south", 16.0, SIGN, "radiation", KEEP, {}),
	# Signals
	("signals north", -17.6, PHOTO, "telescope", KEEP, {"enlarge": 1.25}),
	("signals east", 4.4, PHOTO, "univac", KEEP, {"enlarge": 1.25}),
	("signals west", 5.3, PHOTO, "control", SPARE, {"enlarge": 1.25}),
	("signals south", -16.4, POSTER, "finger", KEEP, {"fixing": "tape"}),
	("signals north", -12.6, SIGN, "quiet", KEEP, {}),
	("signals north", -11.4, CLOCK, None, KEEP, {"y": 2.6}),
	# Crates and briefing room
	("crates north", -16.6, POSTER, "pickup", KEEP, {}),
	("crates west", 12.2, POSTER, "cylinders", SPARE, {}),
	("briefing north", -7.6, POSTER, "careless", KEEP, {}),
	("briefing north", -3.5, POSTER, "buddy", SPARE, {"behind": "Told no one.\nIt already knew.   I.H."}),
	("briefing east", 11.6, PHOTO, "rocket_control", SPARE, {"tilt": -2.0}),
	("briefing west", 10.2, CLOCK, None, KEEP, {"y": 2.6}),
	# Observation and interview
	("observation north", 1.4, POSTER, "what_i_know", KEEP, {}),
	("interview south", 1.5, POSTER, "serve", KEEP, {}),
	("interview west", 12.6, POSTER, "song", SPARE, {"fixing": "tape"}),
	("interview east", 12.6, CLOCK, None, KEEP, {"y": 2.2}),
	# Colonel's office
	("colonel south", 6.75, PHOTO, "avrocar_tunnel", KEEP, {}),
	("colonel east", 12.6, PHOTO, "eniac", SPARE, {}),
	("colonel west", 10.4, CALENDAR, None, SPARE, {}),
	("colonel east", 9.4, CLOCK, None, KEEP, {"y": 2.2, "stopped_at": [10, 47]}),
	# Canteen
	("canteen west", 4.3, POSTER, "orderly", KEEP, {}),
	("canteen east", 3.4, POSTER, "horse", SPARE, {}),
	("canteen west", 6.4, SIGN, "wash", SPARE, {}),
	# Life sciences and specimens
	("life north", 16.6, PHOTO, "manometers", SPARE, {}),
	("life west", 3.4, POSTER, "censored", KEEP, {}),
	("life east", 3.2, SIGN, "eyes", SPARE, {}),
	("life north", 11.0, CLOCK, None, KEEP, {"y": 2.6}),
	("specimens east", 12.0, PHOTO, "reactor", KEEP, {}),
	("specimens south", 10.6, SIGN, "smoking", SPARE, {}),
]
OUT = 0.002 # From the wall's face.


def bare(kind, **more): return prop([], script=f"secret_lab/prints_{kind}", merge=False, **more)
PROPS = {f"lab_prints_{kind}": bare(kind) for kind in ("poster", "clock", "sign", "board", "calendar", "extinguisher")}


def place():
	props = []
	for wall_name, along, kind, what, keep, more in HUNG:
		yaw, face = WALLS[wall_name]
		x, z = (along, face + (OUT if yaw == SOUTHWARD else -OUT)) if yaw in (SOUTHWARD, NORTHWARD) else (face + (OUT if yaw == EASTWARD else -OUT), along)
		more = dict(more)
		y = more.pop("y", 1.55)
		if kind == SIGN:
			more["shows"] = what
		elif what:
			more["print"] = what
		name = f"prints_sign_{what}" if kind == SIGN else f"prints_{what or kind.removeprefix('lab_prints_')}"
		if not what: # Named after its room, so that moving others doesn't rename it.
			name += "_" + (("west_passage" if x < 0 else "east_passage") if "passage" in wall_name else wall_name.split()[0])
		props.append(P(name, kind, x, z, yaw, y=y, **more))
	return {"props": props}


def _view(name, x, z, yaw, pitch=0, **more): return {"name": name, "at": [x, 1.6, z], "yaw": yaw, "pitch": pitch, **more}
VIEWS = [
	_view("office", -0.6, 6.2, 305), _view("office_clock", 0, 2.2, 180, 4), _view("airlock", -7, 4.2, 180),
	_view("west_passage", -8.2, -0.4, 70), _view("west_passage_board", -3.3, -1.0, 180), _view("west_passage_top", -14.0, 0.2, 40),
	_view("east_passage", 4.0, 0.2, 290), _view("east_passage_end", 14.5, -0.4, 265), _view("hangar", -13.4, -5.4, 190), _view("bottle", -17.6, -4.6, 80, -8),
	_view("physics", 9.0, -5.0, 200), _view("cell", 15.4, -11.5, 90), _view("centrifuge", 7, -11.5, 90), _view("signals", -15.5, 4.2, 20),
	_view("briefing", -5.6, 10.4, 20), _view("colonel", 6.9, 11.6, 200), _view("canteen", 6.9, 4.6, 80), _view("life", 11.6, 4.2, 60), _view("specimens", 17.4, 11.6, 270),
	_view("calendar", 3.75, 2.3, 270), _view("sign", 16.0, -8.8, 180), _view("behind", -17.3, 0.3, 180, -5), _view("crooked", 9.0, -1.1, 0), _view("clock", 2.7, 11.5, 262, 12),
	_view("close_poster", -8.2, -0.4, 180, station="Generated/Props/PrintsSilence/Station", use=True),
	_view("close_photo", 5.6, -0.4, 0, station="Generated/Props/PrintsAvrocarShop/Station", use=True),
	_view("close_board", -3.3, -0.4, 180, station="Generated/Props/PrintsBoardWestPassage/Station", use=True),
]
