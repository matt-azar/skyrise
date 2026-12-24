class_name CathedralPipesPlane
extends Prop
## The planing bench. A cast sheet is planed thin and even, a stroke at a time, until it rings. Then it is rolled
## round the mandrel and soldered, and stands on the voicing jack as the next pipe.

const LONG := 1.7
const TOP := 0.88
const THICK := 1.4 # Millimeters as cast
const RIGHT := 0.8
const TORN := 0.5
const STROKE := 0.1
const CURLS := 26

var tin := 0.5
var waves := 0.15
var thickness := THICK
var is_bare := false
var strokes := 0

var _station: PropStation
var _plane: Node3D
var _sheet: MeshInstance3D
var _look: ShaderMaterial
var _curls: MultiMeshInstance3D
var _busy := false
var _way := 1.0


func _ready() -> void:
	remember()
	_look = ShaderMaterial.new()
	_look.shader = CathedralPipesCasting.SHEET
	_look.set_shader_parameter("length_", LONG)
	_look.set_shader_parameter("poured", 1.0)
	_look.set_shader_parameter("set_", 1.0)
	var flat := PlaneMesh.new()
	flat.size = Vector2(LONG, 0.46)
	flat.subdivide_width = 60
	flat.material = _look
	_sheet = part(flat, Vector3(0, TOP + 0.004, 0))
	_plane = pivot(Vector3(-LONG / 2.0 + 0.1, TOP + 0.006, 0.3))
	rounded(Vector3(0.24, 0.055, 0.07), 0.01, Vector3(0, 0.03, 0), "#6f4a2a r0.4", _plane)
	box(Vector3(0.012, 0.1, 0.05), Vector3(0.01, 0.075, 0), "#8d9196 r0.3 m0.8", _plane).rotation.z = 0.5
	rounded(Vector3(0.035, 0.08, 0.03), 0.012, Vector3(-0.08, 0.09, 0), "#6f4a2a r0.4", _plane)
	ball(0.02, Vector3(0.09, 0.07, 0), "#6f4a2a r0.4", _plane)
	var curl := Shapes.tube(PackedVector3Array(_spiral()), 0.0022, Blocks.material("#d3d6da r0.25 m0.6"), 4)
	var places: Array[Transform3D] = []
	for i: int in CURLS:
		var turn := Basis.from_euler(Vector3(sin(i * 3.1) * 0.5, i * 2.4, cos(i * 1.7) * 0.4))
		places.append(Transform3D(turn, Vector3(sin(i * 12.9898) * LONG * 0.52, 0.015 if i % 3 else TOP + 0.02, 0.5 + 0.17 * cos(i * 7.3) if i % 3 else -0.26 + 0.05 * sin(i * 4.0))))
	_curls = CathedralPipesKit.many(self, curl, places, 9.0)
	_station = station("Plane the sheet", "", Vector3(LONG, 0.4, 0.7), Vector3(0, TOP + 0.05, 0), Vector3(0.0, TOP + 0.82, 0.85), Vector3(0, TOP, 0.02))
	_station.began.connect(_tell)
	_station.pressed.connect(_on_pressed)
	var here := Cathedral.of(self)
	if here != null:
		here.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"pipes_sheet":
				lay(float(about.tin), float(about.waves)))
	_show()


func capture() -> Variant:
	return {"tin": tin, "waves": waves, "thickness": thickness, "bare": is_bare, "strokes": strokes}


func restore(state: Variant) -> void:
	tin = float(state.get("tin", tin))
	waves = float(state.get("waves", waves))
	thickness = float(state.get("thickness", thickness))
	is_bare = bool(state.get("bare", false))
	strokes = int(state.get("strokes", 0))
	_show()


## A new sheet on the bench.
func lay(new_tin: float, new_waves: float) -> void:
	tin = new_tin
	waves = new_waves
	thickness = THICK
	is_bare = false
	_show()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") or event.is_action_pressed(&"forward"):
		stroke()
	elif event.is_action_pressed(&"extra"):
		roll()


func stroke() -> void:
	if _busy:
		return
	if is_bare:
		Captions.say(self, "Nothing on the bench. Cast a sheet first.", 3.0)
		return
	_busy = true
	sound("cathedral_pipes_plane", Vector3(0, TOP, 0), -5.0, randf_range(0.93, 1.05) + (RIGHT - thickness) * 0.15)
	var from := -_way * (LONG / 2.0 - 0.12)
	var row := (strokes % 4 - 1.5) * 0.1
	_plane.scale.x = _way
	var move := create_tween()
	move.tween_property(_plane, "position", Vector3(from, TOP + 0.006, row), 0.12)
	move.tween_property(_plane, "position:x", -from, 0.6).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void:
		_busy = false
		_way = -_way
		strokes += 1
		thickness -= STROKE * randf_range(0.8, 1.1)
		waves = maxf(waves - 0.14, 0.0)
		if thickness < TORN:
			is_bare = true
			sound("cathedral_pipes_cut", Vector3(0, TOP, 0), 0.0, 0.5)
			Captions.say(self, "Too thin. It tears like paper, and back in the pot it goes.", 4.0)
		elif is_right():
			Captions.say(self, "Flick it and it rings. That will make a pipe.", 3.0)
		_show()
		_tell())


func is_right() -> bool:
	return not is_bare and thickness <= RIGHT + 0.05 and waves < 0.1


## Round the mandrel, soldered up, and off to the voicing jack.
func roll() -> void:
	if is_bare or _busy:
		return
	if not is_right():
		Captions.say(self, "Not yet. " + ("There are still waves in it." if waves >= 0.1 and thickness <= RIGHT + 0.05 else "It is too thick to roll."), 3.0)
		return
	var here := Cathedral.of(self)
	if here != null:
		here.memory["pipes_blank"] = tin
	is_bare = true
	sound("cathedral_pipes_slab", Vector3(0, TOP, 0), -6.0, 1.3)
	Captions.say(self, "Rolled round the mandrel and soldered. It is on the voicing jack, with no voice yet.", 4.5)
	_show()
	_tell()


func _tell() -> void:
	if is_bare:
		_station.say_hint("The bench is bare. New sheets come from the casting bench")
	else:
		_station.say_hint("%.1f mm. It should be %.1f     [Space]  A stroke of the plane     [Q]  Roll it into a pipe" % [thickness, RIGHT])


func _show() -> void:
	_sheet.visible = not is_bare
	_look.set_shader_parameter("tin", tin)
	_look.set_shader_parameter("waves", waves)
	_look.set_shader_parameter("worked", clampf((THICK - thickness) / (THICK - RIGHT), 0.0, 1.0))
	_curls.multimesh.visible_instance_count = clampi(4 + strokes, 0, CURLS)


func _spiral() -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in 13:
		var turn := i * 0.95
		path.append(Vector3(cos(turn) * (0.012 + i * 0.0012), sin(turn) * (0.012 + i * 0.0012), i * 0.0035))
	return path
