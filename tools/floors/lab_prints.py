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
	"airlock west": (EASTWARD, -9.4), "airlock south": (NORTHWARD, 7.2), "airlock east": (WESTWARD, -4.655),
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
	# Front office
	("office east", 4.4, POSTER, "tilted", KEEP, {}),
	# Airlock
	("airlock west", 6.3, POSTER, "ventilation", SPARE, {}),
	("airlock west", 2.3, SIGN, "visitor", KEEP, {}),
	("airlock east", 2.85, CALENDAR, None, KEEP, {}),
	# West passage
	("passage north", -17.1, POSTER, "key", KEEP, {"y": 1.72, "enlarge": 1.25, "behind": "The key is under\nthe other poster."}),
	("passage south", -13.0, POSTER, "finger", KEEP, {}),
	("passage north", -4.6, BOARD, None, KEEP, {"y": 1.6}),
	("passage west end", -0.45, POSTER, "owl", KEEP, {"fixing": "tape", "tilt": -4.0}),
	("passage west end", -0.45, CLOCK, None, KEEP, {"y": 2.5}),
	# East passage
	("passage north", 9.0, PHOTO, "v173", KEEP, {"enlarge": 1.25, "tilt": 3.0}),
	("passage north", 14.2, PHOTO, "avrocar_shop", KEEP, {"enlarge": 1.25}),
	("passage north", 18.0, POSTER, "running", KEEP, {}),
	("passage south", 10.4, POSTER, "warning", KEEP, {"fixing": "tape"}),
	("passage south", 15.2, POSTER, "unauthorized", KEEP, {}),
	("passage south", 17.2, POSTER, "survival", SPARE, {}),
	("passage east end", 0.0, POSTER, "shelter", KEEP, {}),
	# Hangar
	("hangar south", -5.95, PHOTO, "avrocar_top", KEEP, {"y": 1.4, "enlarge": 1.1}),
	("hangar south", -15.7, POSTER, "eyes", KEEP, {"y": 1.6}),
	("hangar south", -0.5, POSTER, "ladders", SPARE, {"y": 1.6}),
	("hangar west", -3.05, PHOTO, "launch", KEEP, {"y": 1.6, "enlarge": 1.25}),
	("hangar east", -5.88, POSTER, "guard", KEEP, {}),
	("hangar south", -2.6, CLOCK, None, KEEP, {"y": 2.7}),
	# Physics
	("physics south", 4.85, PHOTO, "vanes", KEEP, {"enlarge": 1.25}),
	("physics south", 18.35, PHOTO, "compressor", SPARE, {"enlarge": 1.25, "tilt": -2.5}),
	("physics west", -6.6, POSTER, "switch", KEEP, {}),
	("physics west", -5.3, POSTER, "ground", SPARE, {}),
	("physics east", -3.5, SIGN, "voltage", SPARE, {}),
	("physics south", 9.7, CLOCK, None, KEEP, {"y": 2.6}),
	("physics south", 13.65, BOTTLE, None, KEEP, {"y": 1.15}),
	# Centrifuge and test cell
	("centrifuge east", -13.2, PHOTO, "centrifuge", KEEP, {"enlarge": 1.25}),
	("centrifuge east", -9.7, PHOTO, "gimbals", SPARE, {"enlarge": 1.25, "tilt": 2.0}),
	("centrifuge south", 8.8, SIGN, "return", SPARE, {}),
	("cell west", -9.4, POSTER, "goggles", KEEP, {}),
	# Signals
	("signals north", -15.56, PHOTO, "telescope", KEEP, {}),
	("signals south", -13.3, PHOTO, "univac", KEEP, {"enlarge": 1.1}),
	("signals south", -10.4, PHOTO, "control", SPARE, {"enlarge": 1.1}),
	("signals south", -11.15, SIGN, "quiet", SPARE, {}),
	# Crates and briefing room
	("crates north", -16.6, POSTER, "pickup", KEEP, {}),
	("crates west", 12.2, POSTER, "cylinders", SPARE, {}),
	("crates west", 10.2, BOTTLE, None, SPARE, {"y": 1.15}),
	("briefing north", -7.6, POSTER, "careless", KEEP, {}),
	("briefing north", -3.5, POSTER, "buddy", SPARE, {"behind": "Told no one.\nIt already knew.   I.H."}),
	("briefing east", 11.6, PHOTO, "rocket_control", SPARE, {"tilt": -2.0}),
	("briefing south", -3.4, POSTER, "song", SPARE, {"fixing": "tape"}),
	("briefing west", 10.2, CLOCK, None, KEEP, {"y": 2.6}),
	# Observation. The interview room's walls are padded, so nothing hangs there.
	("observation north", 3.2, POSTER, "what_i_know", KEEP, {}),
	("observation north", -0.2, POSTER, "serve", SPARE, {}),
	# Colonel's office
	("colonel south", 6.75, PHOTO, "avrocar_tunnel", KEEP, {}),
	("colonel east", 12.6, PHOTO, "eniac", SPARE, {}),
	("colonel east", 9.4, CLOCK, None, KEEP, {"y": 2.2, "stopped_at": [10, 47]}),
	# Canteen
	("canteen west", 6.6, POSTER, "orderly", KEEP, {}),
	("canteen east", 2.7, POSTER, "censored", KEEP, {}),
	("canteen east", 4.95, SIGN, "wash", SPARE, {}),
	# Life sciences and specimens
	("life west", 7.4, PHOTO, "manometers", SPARE, {}),
	("life east", 8.1, SIGN, "eyes", SPARE, {}),
	("life north", 12.4, CLOCK, None, KEEP, {"y": 2.55}),
	("specimens north", 18.8, PHOTO, "reactor", KEEP, {}),
	("specimens south", 13.0, SIGN, "smoking", SPARE, {}),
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
	_view("office", 1.6, 5.6, 295), _view("airlock", -6.6, 4.2, 90), _view("airlock_calendar", -5.8, 2.6, 265),
	_view("west_passage", -8.2, -0.4, 70), _view("west_passage_board", -4.6, 0.6, 0), _view("west_passage_top", -14.0, -0.4, 100), _view("west_passage_end", -17.6, -0.45, 90, 6),
	_view("east_passage", 7.4, 0.2, 300), _view("east_passage_south", 13.8, -1.2, 235), _view("east_passage_end", 15.5, -0.4, 265),
	_view("hangar", -13.4, -5.4, 180), _view("hangar_south", -3.4, -6.0, 185), _view("hangar_east", 0.2, -5.6, 270), _view("hangar_west", -16.0, -3.6, 90),
	_view("physics_west", 7.6, -4.9, 120), _view("physics_east", 16.2, -5.2, 210), _view("cell", 14.8, -9.6, 90), _view("centrifuge", 10.0, -11.5, 270),
	_view("signals_north", -14.6, 4.2, 20), _view("signals_south", -12.6, 6.4, 180), _view("crates", -15.4, 12.6, 45), _view("briefing", -5.6, 10.4, 0), _view("briefing_south", -4.0, 11.6, 200), _view("observation", 1.4, 9.8, 0),
	_view("colonel", 6.9, 11.6, 200), _view("canteen", 6.8, 3.6, 250), _view("canteen_west", 7.4, 5.4, 130), _view("life", 11.6, 6.0, 80), _view("life_north", 12.4, 5.0, 0, 6), _view("specimens", 17.6, 11.8, 340), _view("specimens_south", 13.0, 12.4, 180),
	_view("close_poster", -13.0, -0.4, 180, station="Generated/Props/PrintsFinger/Station", use=True),
	_view("close_photo", 14.2, -0.4, 0, station="Generated/Props/PrintsAvrocarShop/Station", use=True),
	_view("close_board", -4.6, -0.4, 0, station="Generated/Props/PrintsBoardWestPassage/Station", use=True),
]
