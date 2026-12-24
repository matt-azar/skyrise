class_name DinerSignsNeon
extends Prop
## A neon sign of the Comet: `sign` names one in data/diner/signs_neon.json, which
## tools/diner/signs_art.py writes. Or give it `runs`, plain tubes for along an edge.
##
## All tubes and bulbs are one mesh with one shader. The switches in the box behind the
## tower work every sign of the same `circuit`. The origin is the middle of the sign's
## lower edge, and it faces +Z.

const GROUP := &"diner_signs_neon"
const FILE := "res://data/diner/signs_neon.json"
const GLASS := preload("res://game/props/diner/signs_neon.gdshader")
const GLOW := preload("res://game/props/diner/signs_glow.gdshader")
const SIDES := 6

@export var sign := ""
## Tubes as [color, radius, [[x, y, z], ...]], for a sign that is only lines.
@export var runs: Array = []
## Bulbs as [color, radius, gap, [[x, y, z], ...]], which run along their path.
@export var bulbs: Array = []
## Which switch works it: "tower", "roof" or "eaves".
@export var circuit := "tower"
## It lights the wall behind it, this many meters back. Below 0, not at all.
@export var glow_back := 0.03
@export var hums := false
## A soft live light in front, which goes out with the sign.
@export var lamp_color := ""

static var _signs: Dictionary = {}
static var _paint: ShaderMaterial

var on := true

var _tubes: MeshInstance3D
var _halo: MeshInstance3D
var _lamp: OmniLight3D
var _hum: AudioStreamPlayer3D
var _tween: Tween
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _steps := PackedVector2Array()
var _corners := PackedInt32Array()


static func data(id: String) -> Dictionary:
	if _signs.is_empty():
		_signs = Building.read_json(FILE)
	return _signs.get(id, {})


## The work that needs no scene tree. See FloorManager._read.
func prepare() -> void:
	if not _points.is_empty():
		return
	var about := data(sign)
	for run: Dictionary in about.get("tubes", []):
		var step := int(run.step)
		for path: Array in run.paths:
			var line := PackedVector3Array()
			for point: Array in path:
				line.append(Vector3(point[0], point[1], float(run.out) + 0.06))
			bend(line, float(run.thick), Color(String(run.tint)), -1.0 if step < 0 else step / 4.0)
	for run: Array in runs:
		bend(_line(run[2]), float(run[1]), Color(String(run[0])), -1.0)
	for row: Array in bulbs:
		string(_line(row[3]), float(row[1]), float(row[2]), Color(String(row[0])))


func _ready() -> void:
	prepare()
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = GLASS
	add_to_group(GROUP)
	_tubes = part(_mesh(), Vector3.ZERO)
	_tubes.material_override = _paint
	_tubes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tubes.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var about := data(sign)
	if not about.is_empty():
		_make_letters(about.plates)
		if glow_back >= 0.0:
			_make_glow(Vector2(about.size[0], about.size[1]))
	if hums:
		_hum = loop("loop_reststop_neon", Vector3(0, 0.5, 0.2), -21.0, 9.0)
	if not lamp_color.is_empty():
		_lamp = lamp(Vector3(0, 0.6, 1.3), Color(lamp_color), 1.6, 8.0)
	_show(1.0 if on else 0.0)
	if hums and on:
		_hum.play()


## Called by the box for its whole circuit. Cold neon stutters before it catches.
func switch(which: String, now: bool, at_once := false) -> void:
	if which != circuit or now == on:
		return
	on = now
	if _tween != null:
		_tween.kill()
	if _hum != null:
		_hum.playing = on
	if at_once or not on:
		_show(1.0 if on else 0.0)
		return
	_tween = create_tween()
	_tween.tween_interval(float(absi(hash(name)) % 5) * 0.09)
	for step: Vector2 in [Vector2(0.2, 0.05), Vector2(0.7, 0.05), Vector2(0.05, 0.12), Vector2(0.9, 0.04), Vector2(0.3, 0.08), Vector2(1.0, 0.01)]:
		_tween.tween_callback(_show.bind(step.x))
		_tween.tween_interval(step.y)


func triangles() -> int:
	return _corners.size() / 3


func _show(power: float) -> void:
	_tubes.set_instance_shader_parameter(&"power", power)
	if _halo != null:
		_halo.set_instance_shader_parameter(&"power", power)
		_halo.visible = power > 0.0
	if _lamp != null:
		_lamp.visible = power > 0.5


static func _line(points: Array) -> PackedVector3Array:
	var line := PackedVector3Array()
	for point: Array in points:
		line.append(Vector3(point[0], point[1], point[2]))
	return line


## Adds one tube, closed at its ends.
func bend(path: PackedVector3Array, radius: float, tint: Color, step: float) -> void:
	var color := tint.srgb_to_linear()
	var across := Vector3.ZERO
	var last := path.size() - 1
	if last < 1:
		return
	var closed := path[0].distance_to(path[last]) < 0.001
	for i: int in path.size():
		var before := path[last - 1] if closed and i == 0 else path[maxi(i - 1, 0)]
		var after := path[1] if closed and i == last else path[mini(i + 1, last)]
		var along := (after - before).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.BACK if absf(along.z) < 0.9 else Vector3.UP).normalized()
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along).normalized()
		if not closed and i == 0:
			_ring(path[i] - along * radius * 0.6, across, up, radius * 0.3, color, step, false)
		_ring(path[i], across, up, radius, color, step, i > 0 or not closed)
		if not closed and i == last:
			_ring(path[i] + along * radius * 0.6, across, up, radius * 0.3, color, step, true)


func _ring(at: Vector3, across: Vector3, up: Vector3, radius: float, color: Color, step: float, joined: bool) -> void:
	var first := _points.size()
	for side: int in SIDES:
		var way := across * cos(TAU * side / SIDES) + up * sin(TAU * side / SIDES)
		_points.append(at + way * radius)
		_normals.append(way)
		_colors.append(color)
		_steps.append(Vector2(step, 0))
	if not joined:
		return
	for side: int in SIDES:
		var next := (side + 1) % SIDES
		_corners.append_array(PackedInt32Array([first - SIDES + side, first + side, first + next, first - SIDES + side, first + next, first - SIDES + next]))


## Adds round bulbs along a path. Every third one lights at a time.
func string(path: PackedVector3Array, radius: float, gap: float, tint: Color) -> void:
	var color := tint.srgb_to_linear()
	var left := 0.0
	var count := 0
	for i: int in path.size() - 1:
		var long := path[i].distance_to(path[i + 1])
		while left < long:
			_bulb(path[i].lerp(path[i + 1], left / long), radius, color, (count % 3) / 3.0)
			count += 1
			left += gap
		left -= long


func _bulb(at: Vector3, radius: float, color: Color, step: float) -> void:
	for level: int in 3: # From the wall out to the tip
		var angle := [0.0, 0.7, 1.35][level] as float
		_ring(at + Vector3(0, 0, sin(angle) * radius * 1.3), Vector3.RIGHT, Vector3.UP, radius * cos(angle), color, step, false)
		var first := _points.size() - SIDES
		for side: int in SIDES:
			_normals[first + side] = (_normals[first + side] * cos(angle) + Vector3.BACK * sin(angle)).normalized()
			if level > 0:
				var next := (side + 1) % SIDES
				_corners.append_array(PackedInt32Array([first - SIDES + side, first + next, first + side, first - SIDES + side, first - SIDES + next, first + next]))
	var tip := _points.size()
	_points.append(at + Vector3(0, 0, radius * 1.3))
	_normals.append(Vector3.BACK)
	_colors.append(color)
	_steps.append(Vector2(step, 0))
	for side: int in SIDES:
		_corners.append_array(PackedInt32Array([tip - SIDES + side, tip - SIDES + (side + 1) % SIDES, tip]))


func _mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _steps
	arrays[Mesh.ARRAY_INDEX] = _face_out()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Turns every triangle so that its front is on the outside.
func _face_out() -> PackedInt32Array:
	for i: int in range(0, _corners.size(), 3):
		var a := _corners[i]
		var b := _corners[i + 1]
		var c := _corners[i + 2]
		if (_points[b] - _points[a]).cross(_points[c] - _points[a]).dot(_normals[a] + _normals[b] + _normals[c]) > 0.0:
			_corners[i + 1] = c
			_corners[i + 2] = b
	return _corners


## Solid letters for the tubes to stand on, all in one mesh.
func _make_letters(plates: Array) -> void:
	var made := BowlingAssembly.new()
	for plate: Dictionary in plates:
		var letters := TextMesh.new()
		letters.text = plate.text
		letters.font = Lettering.font(plate.font)
		letters.font_size = 64
		letters.pixel_size = float(plate.high) / 64.0
		letters.depth = float(plate.depth)
		letters.curve_step = 2.5
		var middle := letters.get_aabb().get_center()
		made.add(letters, Vector3(plate.at[0], plate.at[1], float(plate.depth) / 2.0) - middle, plate.paint)
	if not plates.is_empty():
		part(made.build(), Vector3.ZERO)


func _make_glow(size: Vector2) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var light := ShaderMaterial.new()
	light.shader = GLOW
	light.set_shader_parameter(&"shape", load("res://art/textures/diner_signs/glow_%s.png" % sign))
	_halo = part(quad, Vector3(0, size.y / 2.0, -glow_back + 0.035))
	_halo.material_override = light
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
