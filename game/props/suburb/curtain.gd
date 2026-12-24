class_name SuburbCurtain
extends Prop
## Curtains on a rod. Drawn, they glow with the lamp of the room behind them.
## The origin is on the wall over the middle of the window sill's ground, facing in.

@export var lamp_id := ""
@export var width := 1.3
@export var top := 2.2
@export var bottom := 0.62
@export var cloth := "#efe6d2"
@export var drawn := true

var _sides: Array[Node3D] = []
var _material: StandardMaterial3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(cloth)
	_material.roughness = 0.95
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.emission_enabled = true
	_material.emission = Color(cloth) * Color("#ffa850")
	tube([Vector3(-width / 2 - 0.12, top, 0.07), Vector3(width / 2 + 0.12, top, 0.07)], 0.011, "brass")
	for side: float in [-1.0, 1.0]:
		ball(0.02, Vector3(side * (width / 2 + 0.13), top, 0.07), "brass")
		var hung := pivot(Vector3(side * (width / 2 + 0.05), 0, 0.07))
		var drape := part(_folds(-side), Vector3.ZERO, hung)
		drape.material_override = _material
		drape.visibility_range_end = 0.0
		_sides.append(hung)
	_handle = handle("", Vector3(width + 0.2, top - bottom, 0.12), Vector3(0, (top + bottom) / 2, 0.08), func(_player: Player) -> void:
		sound("curtain", Vector3(0, top, 0), -14.0, 1.25)
		_draw(not drawn))
	SuburbTown.of(self).lamp_turned.connect(func(id: String, _on: bool) -> void:
		if id == lamp_id:
			_glow())
	_glow()
	_draw(drawn, true)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	_draw(bool(state), true)


func _draw(now: bool, instant := false) -> void:
	drawn = now
	_handle.prompt = "Open the curtains" if now else "Close the curtains"
	if _tween != null:
		_tween.kill()
	var wide := 1.0 if now else 0.24
	if instant:
		for side: Node3D in _sides:
			side.scale.x = wide
		return
	_tween = create_tween().set_parallel()
	for side: Node3D in _sides:
		_tween.tween_property(side, ^"scale:x", wide, 0.7).set_trans(Tween.TRANS_SINE)


func _glow() -> void:
	_material.emission_energy_multiplier = 1.7 if SuburbTown.of(self).is_lit(lamp_id) else 0.0


## A pleated half, from its outer edge toward the middle.
func _folds(way: float) -> ArrayMesh:
	const STEPS := 28
	var wide := width / 2 + 0.06
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in STEPS + 1:
		var t := float(i) / STEPS
		var turn := t * TAU * 6.0
		tool.set_normal(Vector3(-cos(turn) * 0.8 * way, 0, 1).normalized())
		var ends: Array[Vector3] = [Vector3(way * wide * t, top - 0.01, sin(turn) * 0.018), Vector3(way * wide * t, bottom, sin(turn) * 0.028)]
		if way > 0.0: # So both halves are seen from their front in the room.
			ends.reverse()
		for end: Vector3 in ends:
			tool.add_vertex(end)
	return tool.commit()
