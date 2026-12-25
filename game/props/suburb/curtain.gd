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
	_material = SuburbKit.dyed(cloth).duplicate() as StandardMaterial3D
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.emission_enabled = true
	_material.emission = Color(cloth) * Color("#ffa850")
	tube([Vector3(-width / 2 - 0.12, top, 0.07), Vector3(width / 2 + 0.12, top, 0.07)], 0.011, "brass")
	for side: float in [-1.0, 1.0]:
		part(SuburbKit.mesh("furniture/small", "finial"), Vector3(side * (width / 2 + 0.12), top, 0.07)).rotation.y = 0.0 if side > 0.0 else PI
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


## A pleated half, from its outer edge toward the middle: pinched under the rod,
## fuller below, with a hem.
func _folds(way: float) -> ArrayMesh:
	const PLEATS := 7
	const ACROSS := PLEATS * 10
	var rows: Array[float] = [0.028, 0.0, -0.045, -0.075, -0.16, -(top - bottom) * 0.55, bottom - top + 0.07, bottom - top + 0.055, bottom - top]
	var wide := width / 2 + 0.06
	var places: Array[PackedVector3Array] = []
	for r: int in rows.size():
		var line := PackedVector3Array()
		var low := -rows[r] / (top - bottom)
		var deep := 0.012 if r < 2 else (0.006 if r < 4 else lerpf(0.015, 0.03, low))
		for i: int in ACROSS + 1:
			var t := float(i) / ACROSS
			var turn := t * TAU * PLEATS + 0.5 * low * sin(t * 9.0 + 1.0)
			var swell := sin(turn) * deep * (1.0 + 0.3 * sin(t * 23.0))
			var lean := cos(turn) * deep * 0.35 if r > 3 else 0.0
			var hem := 0.0016 if r > 6 else 0.0
			line.append(Vector3(way * (wide * t + lean), top + rows[r], swell + hem))
		places.append(line)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: int in rows.size():
		for i: int in ACROSS + 1:
			tool.set_uv(Vector2(float(i) / ACROSS * wide * 1.6, -rows[r]))
			tool.set_color(Color.WHITE * (0.82 + 0.18 * clampf(places[r][i].z / 0.025, -1.0, 1.0)))
			tool.add_vertex(places[r][i])
	for r: int in rows.size() - 1:
		for i: int in ACROSS:
			var a := r * (ACROSS + 1) + i
			var b := a + ACROSS + 1
			for k: int in ([a, a + 1, b, a + 1, b + 1, b] if way > 0.0 else [a, b, a + 1, a + 1, b, b + 1]):
				tool.add_index(k)
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()
