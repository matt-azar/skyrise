class_name LabSaucerMarks
extends Node3D
## What the craft has pressed into the park's lawn: trails where its beam went, and a
## figure wherever it stood still. They are kept in the lab's memory, in whole meters.

signal pressed(kind: int)

const TRAILS := 500
const FIGURES := 40
const STEP := 4.0
const STILL := 1.8 # Seconds in one place before a figure grows.
const KINDS := 7
const HEIGHT := 0.12

var figures: Array = [] ## Each x, z, radius, kind and turn in degrees.
var trail: Array = [] ## x and z of one press after another.

var _many := MultiMesh.new()
var _look := ShaderMaterial.new()
var _grown: Dictionary[int, float] = {} # Figures that are still opening, 0 to 1.
var _still := 0.0
var _was := Vector2.INF
var _done := false # Whether this stop has had its figure.
var _next_slot := 0


func _ready() -> void:
	name = "Marks"
	_look.shader = load("res://game/props/secret_lab/saucer_marks.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.0
	plane.material = _look
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_custom_data = true
	_many.mesh = plane
	_many.instance_count = TRAILS + FIGURES
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	node.layers = City.OUTDOORS
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-230, -1, -4190), Vector3(860, 3, 3790))
	add_child(node)
	var lab := SecretLab.of(self)
	if lab != null:
		var kept: Dictionary = lab.memory.get_or_add("saucer", {})
		figures = kept.get_or_add("figures", [])
		trail = kept.get_or_add("trail", [])
	draw_all()


func draw_all() -> void:
	for i: int in _many.instance_count:
		_many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	for i: int in trail.size() / 2:
		_put(i, Vector2(trail[i * 2], trail[i * 2 + 1]), 3.6, 0, 0.0, 1.0, 0.0)
	for i: int in figures.size():
		_draw_figure(i, 1.0, 0.0)
	_next_slot = trail.size() / 2


func _draw_figure(i: int, grown: float, fresh: float) -> void:
	var figure: Array = figures[i]
	_put(TRAILS + i, Vector2(figure[0], figure[1]), float(figure[2]), int(figure[3]), deg_to_rad(float(figure[4])), grown, fresh)


func _put(slot: int, at: Vector2, radius: float, kind: int, turn: float, grown: float, fresh: float) -> void:
	_many.set_instance_transform(slot, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(radius, 1, radius)), Vector3(at.x, HEIGHT, at.y)))
	_many.set_instance_custom_data(slot, Color(kind, grown, fresh, 1.0 / radius))


## `at` is where the beam meets the lawn, `speed` how fast that moves.
func press(delta: float, at: Vector2, speed: float) -> void:
	if _was == Vector2.INF or at.distance_to(_was) >= STEP:
		if _was != Vector2.INF or trail.is_empty():
			_add_trail(at)
		_was = at
	if speed < 2.2:
		_still += delta
		if _still > STILL and not _done:
			_done = true
			_add_figure(at)
	elif speed > 5.0:
		_still = 0.0
		_done = false


## The beam has left the lawn or gone out.
func lift() -> void:
	_was = Vector2.INF
	_still = 0.0
	_done = false


func _add_trail(at: Vector2) -> void:
	if trail.size() >= TRAILS * 2: # The oldest grass has stood up again.
		trail.pop_front()
		trail.pop_front()
	trail.append(roundf(at.x * 10.0) / 10.0)
	trail.append(roundf(at.y * 10.0) / 10.0)
	_put(_next_slot % TRAILS, at, 3.6, 0, 0.0, 1.0, 0.0)
	_next_slot += 1


func _add_figure(at: Vector2) -> void:
	for figure: Array in figures: # One on top of another would only be a smudge.
		if at.distance_to(Vector2(figure[0], figure[1])) < float(figure[2]) * 0.9:
			return
	if figures.size() >= FIGURES:
		figures.pop_front()
		_grown.clear()
		for i: int in figures.size():
			_draw_figure(i, 1.0, 0.0)
	var kind := 1 + figures.size() % (KINDS - 1)
	figures.append([roundf(at.x), roundf(at.y), 26.0 if LabSaucerMap.is_lawn(at) else 15.0, kind, float((figures.size() * 47) % 360)])
	_grown[figures.size() - 1] = 0.0
	pressed.emit(kind)


func tick(delta: float) -> void:
	for i: int in _grown.keys():
		_grown[i] += delta / 4.0
		_draw_figure(i, minf(_grown[i], 1.0), clampf(3.0 - _grown[i], 0.0, 1.0))
		if _grown[i] > 3.0:
			_grown.erase(i)
