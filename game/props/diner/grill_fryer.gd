class_name DinerGrillFryer
extends Node3D
## Two baskets over hot fat, and the pan where they are tipped out. Its origin is on the
## top of the back bar, midway between the two wells.

const WELLS: Array[Vector3] = [Vector3(-0.15, 0, 0.02), Vector3(0.15, 0, 0.02)]
const PAN := Vector3(0.45, 0.03, 0.1)
const UP := 0.13
const DOWN := -0.075
const SECONDS: Dictionary[String, float] = {"fries": 13.0, "onion_rings": 11.0}
const HEAPS: Dictionary[String, String] = {"fries": "fries", "onion_rings": "rings"}

## {"item", "done", "down", "shaken"} for each.
var baskets: Array[Dictionary] = [{"item": "", "done": 0.0, "down": false, "shaken": false}, {"item": "", "done": 0.0, "down": false, "shaken": false}]
## What was tipped out: {"item", "done", "shaken", "salt"}, or empty.
var pan: Dictionary = {}

var _wires: Array[Node3D] = []
var _heaps: Array[MeshInstance3D] = []
var _oils: Array[MeshInstance3D] = []
var _smoke: MultiMesh
var _tipped: Node3D
var _tick := 0.0

static var _wire: ArrayMesh


func _init() -> void:
	name = "Fryer"
	for i: int in 2:
		var oil := MeshInstance3D.new()
		oil.name = "Oil%d" % i
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(0.235, 0.37)
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://game/props/diner/grill_oil.gdshader")
		sheet.material = paint
		oil.mesh = sheet
		oil.position = WELLS[i] + Vector3(0, -0.03, 0)
		oil.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(oil)
		_oils.append(oil)
		var holder := Node3D.new()
		holder.name = "Basket%d" % i
		holder.position = WELLS[i] + Vector3(0, UP, 0)
		add_child(holder)
		var cage := MeshInstance3D.new()
		cage.mesh = wire()
		cage.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		holder.add_child(cage)
		_wires.append(holder)
		var heap := MeshInstance3D.new()
		heap.name = "Heap"
		heap.position = Vector3(0, -0.062, 0)
		heap.scale = Vector3(0.92, 1.0, 1.85)
		heap.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		holder.add_child(heap)
		_heaps.append(heap)
	_tipped = Node3D.new()
	_tipped.name = "Pan"
	_tipped.position = PAN
	add_child(_tipped)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.24, 0.5)
	quad.center_offset = Vector3(0, 0.25, 0)
	var steam := ShaderMaterial.new()
	steam.shader = preload("res://game/props/diner/grill_smoke.gdshader")
	quad.material = steam
	_smoke = MultiMesh.new()
	_smoke.transform_format = MultiMesh.TRANSFORM_3D
	_smoke.use_custom_data = true
	_smoke.mesh = quad
	_smoke.instance_count = 2
	for i: int in 2:
		_smoke.set_instance_transform(i, Transform3D(Basis.IDENTITY, WELLS[i]))
	_smoke.custom_aabb = AABB(Vector3(-0.5, 0, -0.3), Vector3(1, 0.6, 0.6))
	var clouds := MultiMeshInstance3D.new()
	clouds.name = "Steam"
	clouds.multimesh = _smoke
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clouds.visibility_range_end = 9.0
	add_child(clouds)


## A basket of wire with a long handle toward the cook.
static func wire() -> ArrayMesh:
	if _wire != null:
		return _wire
	const STEEL := "#a9adb0 r0.35 m0.8"
	var made := BowlingAssembly.new()
	var half := Vector2(0.098, 0.15)
	for y: float in [0.0, -0.032, -0.064]:
		var near := 1.0 + y * 1.2
		for side: float in [-1.0, 1.0]:
			made.box(Vector3(half.x * 2.0 * near, 0.003 if y < 0 else 0.006, 0.003), Vector3(0, y, side * half.y * near), STEEL)
			made.box(Vector3(0.003, 0.003 if y < 0 else 0.006, half.y * 2.0 * near), Vector3(side * half.x * near, y, 0), STEEL)
	for i: int in 9:
		for side: float in [-1.0, 1.0]:
			made.box(Vector3(0.002, 0.066, 0.002), Vector3((i - 4) * 0.0235, -0.033, side * half.y * 0.965), STEEL)
	for i: int in 13:
		for side: float in [-1.0, 1.0]:
			made.box(Vector3(0.002, 0.066, 0.002), Vector3(side * half.x * 0.965, -0.033, (i - 6) * 0.0235), STEEL)
		made.box(Vector3(half.x * 1.86, 0.002, 0.002), Vector3(0, -0.066, (i - 6) * 0.0225), STEEL)
	for i: int in 7:
		made.box(Vector3(0.002, 0.002, half.y * 1.86), Vector3((i - 3) * 0.028, -0.067, 0), STEEL)
	for side: float in [-1.0, 1.0]:
		made.tube([Vector3(side * 0.04, 0.0, 0.15), Vector3(side * 0.018, 0.03, 0.2), Vector3(side * 0.012, 0.045, 0.26)], 0.0035, STEEL, 6)
	made.rounded(Vector3(0.034, 0.02, 0.15), 0.009, Vector3(0, 0.058, 0.325), "#c4202b r0.4", Vector3(14, 0, 0))
	_wire = made.build()
	return _wire


## Which basket is near a place, or -1. `at` is x and z from the origin.
func under(at: Vector2) -> int:
	for i: int in 2:
		if absf(at.x - WELLS[i].x) < 0.145 and at.y > -0.24 and at.y < 0.36:
			return i
	return -1


func is_over_pan(at: Vector2) -> bool:
	return absf(at.x - PAN.x) < 0.12 and absf(at.y - PAN.z) < 0.24


## Fills a basket. False if it is full or in the fat.
func fill(i: int, item: String) -> bool:
	if not String(baskets[i].item).is_empty() or baskets[i].down:
		return false
	baskets[i] = {"item": item, "done": 0.0, "down": false, "shaken": false}
	show_all()
	return true


func lower(i: int, down: bool) -> void:
	baskets[i].down = down
	if down:
		baskets[i].shaken = false
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_wires[i], "position:y", WELLS[i].y + (DOWN if down else UP), 0.35)
	if not down:
		move.parallel().tween_property(_wires[i], "rotation:x", 0.09, 0.3)
	else:
		move.parallel().tween_property(_wires[i], "rotation:x", 0.0, 0.2)
	show_all()


## Two good shakes over the fat.
func shake(i: int) -> void:
	baskets[i].shaken = true
	var home := WELLS[i] + Vector3(0, UP, 0)
	var move := create_tween()
	for k: int in 6:
		move.tween_property(_wires[i], "position", home + Vector3(0, 0.035 if k % 2 == 0 else -0.012, 0.012 * (k % 3 - 1)), 0.06)
	move.tween_property(_wires[i], "position", home, 0.08)
	var toss := create_tween()
	for k: int in 3:
		toss.tween_property(_heaps[i], "position:y", -0.03, 0.06)
		toss.tween_property(_heaps[i], "position:y", -0.062, 0.06)


## Tips a basket out into the pan. False if something is still in it.
func tip(i: int) -> bool:
	if not pan.is_empty() or String(baskets[i].item).is_empty() or baskets[i].down:
		return false
	pan = {"item": baskets[i].item, "done": baskets[i].done, "shaken": baskets[i].shaken, "salt": false}
	baskets[i] = {"item": "", "done": 0.0, "down": false, "shaken": false}
	var home := WELLS[i] + Vector3(0, UP, 0)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_wires[i], "transform", Transform3D(Basis(Vector3.BACK, -1.9), PAN + Vector3(-0.06, 0.2, 0)), 0.3)
	move.tween_callback(show_all)
	move.tween_property(_wires[i], "transform", Transform3D(Basis.IDENTITY, home), 0.35)
	return true


func salt() -> void:
	pan.salt = true
	show_all()


## The dish in the pan, and empties it.
func take() -> Dictionary:
	var done := float(pan.done)
	var good := 1.0 - clampf(absf(done - 1.15) - 0.25, 0.0, 1.0) * 0.6
	var quality := clampf(good * 0.86 + (0.09 if pan.salt else 0.0) + (0.05 if pan.shaken else 0.0), 0.2, 1.0)
	var made := {"item": pan.item, "quality": snappedf(quality, 0.01), "done": snappedf(done, 0.01), "salt": pan.salt, "shaken": pan.shaken}
	pan = {}
	show_all()
	return made


func is_busy() -> bool:
	return baskets.any(func(basket: Dictionary) -> bool: return basket.down)


## How hard the fat boils: hardest while the food is still raw.
func boil() -> float:
	var most := 0.0
	for basket: Dictionary in baskets:
		if basket.down:
			most = maxf(most, 0.15 if String(basket.item).is_empty() else lerpf(1.0, 0.4, clampf(float(basket.done), 0.0, 1.0)))
	return most


func cook(delta: float) -> void:
	for basket: Dictionary in baskets:
		if basket.down and not String(basket.item).is_empty():
			var done := float(basket.done)
			basket.done = minf(done + delta / float(SECONDS[basket.item]) * (1.0 if done < 1.0 else 0.5), 3.0)
	_tick += delta
	if _tick > 0.15:
		_tick = 0.0
		show_all()


func show_all() -> void:
	for i: int in 2:
		var basket := baskets[i]
		var item := String(basket.item)
		_heaps[i].visible = not item.is_empty()
		if not item.is_empty():
			_heaps[i].mesh = DinerGrillFood.piece(HEAPS[item])
			_heaps[i].set_instance_shader_parameter(&"done", Vector2(float(basket.done), float(basket.done)))
		var hard := (lerpf(1.0, 0.4, clampf(float(basket.done), 0.0, 1.0)) if not item.is_empty() else 0.1) if basket.down else 0.02
		_oils[i].set_instance_shader_parameter(&"busy", hard)
		_smoke.set_instance_custom_data(i, Color(hard * 0.4 if basket.down else 0.0, smoothstep(1.6, 2.4, float(basket.done)), 0, 0))
	for old: Node in _tipped.get_children():
		old.free()
	if not pan.is_empty():
		var heap := MeshInstance3D.new()
		heap.name = "Heap"
		heap.mesh = DinerGrillFood.piece(HEAPS[pan.item])
		heap.scale = Vector3(1.0, 0.8, 1.4)
		heap.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		heap.set_instance_shader_parameter(&"done", Vector2(float(pan.done), float(pan.done)))
		_tipped.add_child(heap)


func capture() -> Dictionary:
	return {"baskets": baskets.duplicate(true), "pan": pan.duplicate()}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("baskets", [])
	for i: int in mini(saved.size(), 2):
		var basket: Dictionary = saved[i]
		baskets[i] = {"item": String(basket.item), "done": float(basket.done), "down": bool(basket.down), "shaken": bool(basket.shaken)}
		_wires[i].position.y = WELLS[i].y + (DOWN if baskets[i].down else UP)
	pan = (state.get("pan", {}) as Dictionary).duplicate()
	show_all()
