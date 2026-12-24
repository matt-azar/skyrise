extends Prop
## A globe that is a drinks cabinet. The northern half tips back.

const MIDDLE := 0.78
const SIZE := 0.3

var _lid: Node3D
var _handle: Interactable
var _rye: Interactable
var _is_open := false
var _spin: Node3D


func _ready() -> void:
	remember()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/penthouse/globe.gdshader")
	var low: Array[Vector2] = []
	var high: Array[Vector2] = []
	for i: int in 9:
		var angle := PI / 2.0 * i / 8.0
		low.append(Vector2(sin(angle), -cos(angle)) * SIZE)
		high.append(Vector2(cos(angle), sin(angle)) * SIZE)
	_spin = pivot(Vector3(0, MIDDLE, 0))
	part(Shapes.lathe(PackedVector2Array(low), paint, 32), Vector3.ZERO, _spin)
	lathe([Vector2(SIZE, 0), Vector2(SIZE - 0.02, 0.0), Vector2(SIZE - 0.03, -0.1), Vector2(0, -0.1)], Vector3.ZERO, "pent_velvet", _spin)
	_lid = pivot(Vector3(0, MIDDLE + 0.002, -SIZE))
	var dome := part(Shapes.lathe(PackedVector2Array(high), paint, 32), Vector3(0, 0, SIZE), _lid)
	var lining: Array[Vector2] = []
	for i: int in 9:
		var angle := PI / 2.0 * (8 - i) / 8.0
		lining.append(Vector2(cos(angle), sin(angle)) * (SIZE - 0.012))
	lathe(lining, dome.position, "pent_velvet", _lid)
	lathe([Vector2(SIZE - 0.012, 0.0), Vector2(SIZE, 0.0)], dome.position, "pent_brass", _lid)
	ball(0.012, dome.position + Vector3(0, 0.02, SIZE + 0.006), "pent_brass", _lid)
	var bottle := part(PenthouseDrinks.bottle_mesh("square", "#6e3410 r0.08"), Vector3(-0.09, -0.1, -0.03), _spin)
	bottle.rotation.y = 0.6
	lathe([Vector2(0.02, 0), Vector2(0.021, 0.02), Vector2(0.012, 0.045), Vector2(0, 0.046)], bottle.position + Vector3(0, 0.246, 0), "pent_brass", _spin)
	for i: int in 3:
		part(PenthouseDrinks.glass_mesh("tumbler"), Vector3(0.05 + 0.085 * (i % 2), -0.1, -0.09 + 0.09 * i), _spin)
	_handle = handle("Open the globe", Vector3(0.62, 0.34, 0.62), dome.position + Vector3(0, 0.16, 0), func(_player: Player) -> void: _swing(not _is_open), _lid)
	_rye = handle("Pour a rye", Vector3(0.4, 0.16, 0.3), Vector3(0, MIDDLE + 0.02, 0.05), func(player: Player) -> void:
		sound("penthouse_glass", Vector3(0, MIDDLE, 0), -12.0)
		Hands.of(player).take(PenthouseDrinks.serve({PenthouseDrinks.RYE: 2.0}, "tumbler", 0, false)))
	_rye.enabled = false
	_swing(false, true)


func capture() -> Variant:
	return _is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	_is_open = now
	_rye.enabled = now
	_handle.prompt = "Close the globe" if now else "Open the globe"
	var turn := deg_to_rad(-100.0) if now else 0.0
	if instant:
		_lid.rotation.x = turn
		return
	sound("door_open" if now else "door_close", Vector3(0, MIDDLE, 0), -14.0, 1.2)
	create_tween().tween_property(_lid, "rotation:x", turn, 0.7).set_trans(Tween.TRANS_SINE)
