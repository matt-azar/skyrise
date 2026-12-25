class_name MoonControlRadar
extends MoonControlDeck
## The middle console. The scope shows the land round the base, and whatever has
## been driven or flown somewhere. The knob sets how far it looks.

const REACHES: Array[float] = [50.0, 100.0, 200.0, 300.0]
const TURN := 1.9 # Radians a second.
const NEAR := 9.0
const FIXED: Array[String] = ["home_pad", "far_pad", "rim_pad", "earth_set", "probe", "house_rock"]

var reach := 2

var _scope: ShaderMaterial
var _knob: Node3D
var _readout: Label3D
var _angle := 0.0
var _moving: Dictionary[String, Node3D] = {}
var _look := 0.0
var _near := false
var _said := 0


func _make() -> void:
	remember()
	cylinder(0.19, 0.03, Vector3(-0.2, 0.0, 0.006), "#2a2d2e r0.7", panel).rotation.x = PI / 2.0
	var glass := QuadMesh.new()
	glass.size = Vector2.ONE * 0.34
	_scope = ShaderMaterial.new()
	_scope.shader = load("res://game/props/moon/control_scope.gdshader")
	_scope.set_shader_parameter(&"land", load("res://art/textures/moon_control/radar.webp"))
	glass.material = _scope
	part(glass, Vector3(-0.2, 0.0, 0.0225), panel)
	plate("SURFACE RADAR", Vector2(0.24, 0.0), Vector2(0.4, 0.32))
	_knob = pivot(Vector3(0.14, 0.0, 0.006), panel)
	cylinder(0.034, 0.03, Vector3(0, 0, 0.015), "#101112 r0.5", _knob).rotation.x = PI / 2.0
	box(Vector3(0.006, 0.03, 0.004), Vector3(0, 0.018, 0.031), "#eef0ea r0.5", _knob)
	words("RANGE", 0.0175, Vector3(0.14, 0.075, 0.008), Color("eef0ea"), "sign", panel)
	handle("Change the range", Vector3(0.1, 0.12, 0.08), Vector3(0.14, 0, 0.035), func(_who: Player) -> void:
		set_reach((reach + 1) % REACHES.size())
		sound("moon_control_detent", PANEL_AT), panel).name = "Range"
	cylinder(0.02, 0.02, Vector3(0.33, 0.0, 0.012), "#d2571e r0.5", panel).rotation.x = PI / 2.0
	words("LOCATE", 0.0175, Vector3(0.33, 0.055, 0.008), Color("eef0ea"), "sign", panel)
	handle("Locate the vehicles", Vector3(0.1, 0.1, 0.07), Vector3(0.33, 0, 0.03), func(_who: Player) -> void: count(), panel).name = "Count"
	rounded(Vector3(0.34, 0.045, 0.008), 0.003, Vector3(0.24, -0.105, 0.008), "#101112 r0.5", panel)
	_readout = words("", 0.0155, Vector3(0.24, -0.105, 0.0135), Color("a9f0b4"), "terminal", panel)
	set_reach(reach)
	FloorManager.when_complete(_find_movers)


func set_reach(to: int) -> void:
	reach = to
	_scope.set_shader_parameter(&"reach", REACHES[reach])
	_knob.rotation.z = 0.9 - reach * 0.6
	_readout.text = "RANGE %d M" % REACHES[reach]


## Reads out what the scope can see that was not there when the base was built.
func count() -> void:
	sound("moon_control_tone", PANEL_AT, -10.0, 0.8)
	var lines: Array[String] = []
	for id: String in _moving:
		var at := place_of(_moving[id])
		lines.append("%s: %d M, BEARING %03d" % [id, at.length(), int(MoonControl.bearing(Vector3(at.x, 0, at.y)).x)])
	if lines.is_empty():
		lines.append("NO VEHICLES FOUND")
	_readout.text = lines[_said % lines.size()]
	_readout.pixel_size = (0.0155 if _readout.text.length() < 24 else 0.0115) / 64.0
	_said += 1


func capture() -> Variant:
	return reach


func restore(state: Variant) -> void:
	set_reach(int(state))


func _find_movers() -> void:
	for one: Array in [["RoverBuggy", "BUTTERCUP"], ["LanderKatydid", "KATYDID"]]:
		var found := get_parent().get_node_or_null(NodePath(one[0])) as Node3D
		if found != null:
			_moving[one[1]] = found
	_mark()


## Where a prop is, or the part of it that moves, from the base's middle.
static func place_of(thing: Node3D) -> Vector2:
	var at := thing.global_position
	if thing.has_method(&"where"):
		at = thing.call(&"where")
	at -= MoonBase.middle
	return Vector2(at.x, at.z)


func _mark() -> void:
	var marks: Array[Vector4] = [Vector4(0, 0, 2.4, 0)]
	for id: String in _moving:
		var at := place_of(_moving[id])
		marks.append(Vector4(at.x, at.y, 1.2, 1))
	var places: Dictionary = Building.read_json("res://data/moon/rocks.json").places if marks.size() < 8 else {}
	for id: String in FIXED:
		if marks.size() < 8 and places.has(id):
			marks.append(Vector4(places[id][0], places[id][2], 0.8, 0))
	while marks.size() < 8:
		marks.append(Vector4.ZERO)
	_scope.set_shader_parameter(&"marks", marks)


func _process(delta: float) -> void:
	_look -= delta
	if _look < 0.0:
		_look = 1.0
		var camera := get_viewport().get_camera_3d()
		_near = camera != null and camera.global_position.distance_to(global_position) < NEAR
		if _near:
			_mark()
	if _near:
		_angle = fposmod(_angle + TURN * delta, TAU)
		_scope.set_shader_parameter(&"sweep", _angle)
