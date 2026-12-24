class_name LabHangarPlot
extends Prop
## The plotting table for the recorder that came out of the Article. Its pen draws
## where the craft goes while it is out, and can play back the tracks it already knew.

## Points are parts of the map, from its upper left corner.
const TRACKS: Array[Dictionary] = [
	{"title": "July 1947. Arrival.", "path": [Vector2(0.0, 0.08), Vector2(0.2, 0.2), Vector2(0.36, 0.33), Vector2(0.44, 0.42), Vector2(0.49, 0.48), Vector2(0.5, 0.5)]},
	{"title": "Before that. Same week. It seems to have looked around first.", "path": [Vector2(0.62, 0.0), Vector2(0.6, 0.25), Vector2(0.7, 0.42), Vector2(0.62, 0.62), Vector2(0.45, 0.66), Vector2(0.4, 0.5), Vector2(0.46, 0.38), Vector2(0.56, 0.4), Vector2(0.55, 0.52), Vector2(0.5, 0.5)]},
	{"title": "Not dated. We do not know this trip. We do not know this date.", "path": [Vector2(0.5, 0.5), Vector2(0.54, 0.42), Vector2(0.52, 0.3), Vector2(0.42, 0.24), Vector2(0.34, 0.34), Vector2(0.36, 0.52), Vector2(0.46, 0.7), Vector2(0.6, 0.74), Vector2(0.68, 0.6), Vector2(0.6, 0.48), Vector2(0.5, 0.5)]},
]
const MAP := Vector2(1.84, 1.4)
const SECONDS := 9.0

var track := -1
var is_live := false

var _board: Node3D
var _pen: Node3D
var _bar: MeshInstance3D
var _line: MeshInstance3D
var _ink: ImmediateMesh
var _drawn: PackedVector2Array = []
var _along := 0.0
var _motor: AudioStreamPlayer3D
var _handle: Interactable
var _known := 0 # Tracks shown so far
var _flown: Array = []


func _ready() -> void:
	remember()
	_board = pivot(Vector3(0, 1.0, 0.02))
	_board.rotation_degrees.x = -38.0
	LabHangarKit.faces(_board, [["map", MAP, Vector3(0, 0, 0.003)]])
	_ink = ImmediateMesh.new()
	_line = part(_ink, Vector3(0, 0, 0.0055), _board)
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar = box(Vector3(0.024, MAP.y + 0.06, 0.012), Vector3(0, 0, 0.035), LabHangarKit.ALUMINUM, _board)
	_pen = pivot(Vector3(0, 0, 0.03), _board)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.06, 0.05, 0.03), 0.008, Vector3(0, 0, 0.012), LabHangarKit.DARK)
	made.lathe([Vector2(0, 0), Vector2(0.006, 0.01), Vector2(0.006, 0.03), Vector2(0, 0.03)], Vector3(0, 0, -0.025), LabHangarKit.MAGENTA, Vector3(90, 0, 0), 10)
	part(made.build(), Vector3.ZERO, _pen)
	_motor = loop("loop_lab_hangar_plot", Vector3(0, 1.1, 0), -14.0, 14.0)
	_handle = handle("Play back a track", Vector3(0.4, 0.12, 0.12), Vector3(0.62, 0.55, 0.62), func(_player: Player) -> void: play_next())
	_move_pen(Vector2(0.5, 0.5))
	FloorManager.when_complete(func() -> void:
		var lab := SecretLab.of(self)
		if lab != null:
			lab.news.connect(_on_news))


func capture() -> Variant:
	var flown := []
	for at: Vector2 in _flown:
		flown.append([snappedf(at.x, 0.001), snappedf(at.y, 0.001)])
	return {"known": _known, "flown": flown}


func restore(state: Variant) -> void:
	_known = int(state.get("known", 0))
	_flown.clear()
	for at: Array in state.get("flown", []):
		_flown.append(Vector2(at[0], at[1]))
	if not _flown.is_empty():
		_drawn = PackedVector2Array(_flown)
		_draw_line()


func is_running() -> bool:
	return track >= 0


func play_next() -> void:
	sound("plant_throw", Vector3(0.6, 0.6, 0.6), -10.0)
	if is_live:
		Captions.say(self, "The pen is busy. The Article is out.", 3.0)
		return
	var count := TRACKS.size() + (1 if not _flown.is_empty() else 0)
	track = _known % count
	_known += 1
	_along = 0.0
	_drawn = PackedVector2Array()
	Captions.say(self, String(TRACKS[track].title) if track < TRACKS.size() else "Today. Pilot not recorded.", 5.0)
	_motor.play()


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"flight":
		if bool(about.get("away", false)):
			track = -1
			is_live = true
			_flown.clear()
			_drawn = PackedVector2Array([Vector2(0.5, 0.5)])
			_along = 0.0
		elif is_live:
			is_live = false
			_flown.append(Vector2(0.5, 0.5))
			_drawn.append(Vector2(0.5, 0.5))
			_draw_line()
	elif what == &"track" and is_live: # Meters east and south of the tower, if the craft says.
		var at: Array = about.get("at", [0, 0])
		_record(Vector2(0.5 + float(at[0]) / 6000.0, 0.5 + float(at[1]) / 4565.0))


func _record(at: Vector2) -> void:
	at = at.clamp(Vector2(0.02, 0.02), Vector2(0.98, 0.98))
	if _drawn.is_empty() or _drawn[-1].distance_to(at) > 0.004:
		_drawn.append(at)
		_flown.append(at)
		if _flown.size() > 400: # Keep the shape of a long trip.
			var fewer := []
			for i: int in range(0, _flown.size(), 2):
				fewer.append(_flown[i])
			_flown = fewer
		_draw_line()
		_move_pen(at)


func _process(delta: float) -> void:
	if track < 0:
		return
	var path: Array = TRACKS[track].path if track < TRACKS.size() else _flown
	_along = minf(_along + delta / SECONDS, 1.0)
	var at := _curve(path, _along)
	if _drawn.is_empty() or _drawn[-1].distance_to(at) > 0.004 or _along >= 1.0:
		_drawn.append(at)
		_draw_line()
	_move_pen(at)
	if _along >= 1.0:
		track = -1
		_motor.stop()
		sound("plant_tick", Vector3(0, 1, 0), -8.0)


## A smooth way through the points.
func _curve(path: Array, along: float) -> Vector2:
	var place := along * (path.size() - 1)
	var i := mini(floori(place), path.size() - 2)
	var before: Vector2 = path[maxi(i - 1, 0)]
	var after: Vector2 = path[mini(i + 2, path.size() - 1)]
	return (path[i] as Vector2).cubic_interpolate(path[i + 1], before, after, place - i)


func _move_pen(at: Vector2) -> void:
	_pen.position = Vector3((at.x - 0.5) * MAP.x, (0.5 - at.y) * MAP.y, 0.03)
	_bar.position.x = _pen.position.x


func _draw_line() -> void:
	_ink.clear_surfaces()
	if _drawn.size() < 2:
		return
	_ink.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, Blocks.material("#a81f6b r0.8"))
	for i: int in _drawn.size():
		var way := (_drawn[mini(i + 1, _drawn.size() - 1)] - _drawn[maxi(i - 1, 0)]) * MAP
		var side := Vector2(way.y, way.x).normalized() * 0.0045
		var at := Vector2((_drawn[i].x - 0.5) * MAP.x, (0.5 - _drawn[i].y) * MAP.y)
		_ink.surface_set_normal(Vector3(0, 0, 1))
		_ink.surface_add_vertex(Vector3(at.x - side.x, at.y - side.y, 0))
		_ink.surface_set_normal(Vector3(0, 0, 1))
		_ink.surface_add_vertex(Vector3(at.x + side.x, at.y + side.y, 0))
	_ink.surface_end()
