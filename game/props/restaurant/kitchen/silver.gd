class_name RestKitchenSilver
extends RestKitchenWork
## Polishing silver in the passage: rub the tarnish off a tray, then a cloche, until the
## ceiling can be seen in them.

const LIES := Vector3(-0.08, 0.915, 0.03)
const GRID := Vector2i(40, 28)
const ENOUGH := 0.06 ## How much tarnish may be left, on average.

const PIECES: Array[Dictionary] = [
	{"name": "The oval tray", "reach": Vector2(0.3, 0.2), "lump": 0.012, "done": "The ceiling is in it, and a lamp. You are not where you expected."},
	{"name": "The big cloche", "reach": Vector2(0.175, 0.175), "lump": 0.12, "done": "The whole passage, bent round like a smile. Nobody in it."},
	{"name": "The card tray", "reach": Vector2(0.16, 0.12), "lump": 0.01, "done": "Engraved on the back: M. P. It was always his."},
]

var piece := 0
var polished := 0

var _left := PackedFloat32Array()
var _mask: ImageTexture
var _node: MeshInstance3D
var _paint: ShaderMaterial
var _rag: Node3D
var _noise := 0.0
var _changed := false
var _busy := false


func _ready() -> void:
	remember()
	reach = Rect2(-0.75, -0.25, 1.5, 0.5)
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/restaurant/kitchen/tarnish.gdshader") as Shader
	_node = part(null, LIES)
	_rag = pivot(Vector3(0.36, 0.915, 0.16))
	for i: int in 4:
		ball(0.05, Vector3(0.028 * cos(i * 1.7), 0.018, 0.026 * sin(i * 1.7)), "#e2c26a r0.98", _rag).scale = Vector3(1.0, 0.45, 0.9)
	open_station("Polish the silver", Vector3(1.5, 0.3, 0.5), Vector3(0, 1.06, 0.03), Vector3(-0.06, 1.5, 0.42), Vector3(-0.07, 0.92, 0.0), 50.0)
	thing("piece", "", LIES + Vector3(0, 0.03, 0), 0.24)
	_new_piece(0)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	var bytes := PackedByteArray()
	for value: float in _left:
		bytes.append(roundi(value * 255.0))
	return {"piece": piece, "polished": polished, "left": Marshalls.raw_to_base64(bytes)}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	polished = int(was.get("polished", 0))
	_new_piece(posmod(int(was.get("piece", 0)), PIECES.size()))
	var bytes := Marshalls.base64_to_raw(String(was.get("left", "")))
	if bytes.size() == _left.size():
		for i: int in bytes.size():
			_left[i] = bytes[i] / 255.0
		_draw_mask()


## How much tarnish is left on the piece itself, from 1 to 0.
func tarnish() -> float:
	var all := 0.0
	var cells := 0
	for y: int in GRID.y:
		for x: int in GRID.x:
			if _from_middle(x, y).length() <= 0.95:
				all += _left[y * GRID.x + x]
				cells += 1
	return all / cells


## Rubs at a point from the middle of the piece.
func rub(at: Vector3, amount: float) -> void:
	var half: Vector2 = PIECES[piece].reach
	for y: int in GRID.y:
		for x: int in GRID.x:
			var spot := _from_middle(x, y) * half
			var near := 1.0 - spot.distance_to(Vector2(at.x, at.z)) / 0.06
			if near > 0.0:
				var i := y * GRID.x + x
				_left[i] = maxf(_left[i] - amount * minf(near * 2.0, 1.0), 0.0)
	_changed = true


func _from_middle(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) / GRID.x, (y + 0.5) / GRID.y) * 2.0 - Vector2.ONE


func _new_piece(which: int) -> void:
	piece = which
	var half: Vector2 = PIECES[piece].reach
	var flat := Vector2(1.0, half.y / half.x)
	var shape: Mesh
	if piece == 1:
		shape = Shapes.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0.174, 0.006), Vector2(0.166, 0.02), Vector2(0.158, 0.06), Vector2(0.125, 0.11), Vector2(0.07, 0.14), Vector2(0.012, 0.15), Vector2(0.01, 0.165), Vector2(0.02, 0.178), Vector2(0.012, 0.192), Vector2(0, 0.195)]), _paint, 40)
	else:
		var r := half.x
		shape = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(r * 0.86, 0), Vector2(r * 0.97, 0.014), Vector2(r, 0.017), Vector2(r * 0.985, 0.02), Vector2(r * 0.94, 0.014), Vector2(r * 0.84, 0.005), Vector2(0, 0.004)]), _paint, 44, flat)
	_node.mesh = shape
	_paint.set_shader_parameter(&"reach", half)
	_left.resize(GRID.x * GRID.y)
	_left.fill(1.0)
	_draw_mask()


func _draw_mask() -> void:
	var bytes := PackedByteArray()
	bytes.resize(_left.size())
	for i: int in _left.size():
		bytes[i] = roundi(_left[i] * 255.0)
	var image := Image.create_from_data(GRID.x, GRID.y, false, Image.FORMAT_R8, bytes)
	if _mask == null:
		_mask = ImageTexture.create_from_image(image)
		_paint.set_shader_parameter(&"tarnish", _mask)
	else:
		_mask.update(image)
	_changed = false


func _begin() -> void:
	work.say_hint("Hold and rub until you can see the ceiling in it      [Q]  Step back")


func _end() -> void:
	_rag.position = Vector3(0.36, 0.915, 0.16)


func _offers(id: String) -> String:
	return "" if _busy or id != "piece" else PIECES[piece].name if is_working() else "%s. Hold and rub" % PIECES[piece].name


func _work(_delta: float) -> void:
	var on := hand - LIES
	if work.is_held() and not down: # By key, the cloth finds its own way about.
		var clock := Engine.get_physics_frames() * 0.05
		var half: Vector2 = PIECES[piece].reach
		on = Vector3(sin(clock * 1.9) * half.x * 0.92, 0, sin(clock * 2.83 + clock * 0.11) * half.y * 0.92)
	on.y = 0.0
	var high := maxf(float(PIECES[piece].lump) * (1.25 - on.length() * 5.0), 0.012) if piece == 1 else 0.008
	var rubs := is_working() and not _busy
	_rag.position = LIES + on + Vector3(0, high + (0.0 if rubs else 0.045), 0)
	if rubs and effort > 0.0:
		rub(on, effort * 3.4)
		_noise -= effort
		if _noise < 0.0:
			_noise = 0.13
			sound("restaurant_kitchen_rub", LIES, -18.0, randf_range(0.9, 1.25))
	if _changed:
		_draw_mask()
		if tarnish() < ENOUGH:
			_shine()


func _shine() -> void:
	_busy = true
	polished += 1
	_left.fill(0.0)
	_draw_mask()
	sound("restaurant_kitchen_squeak", LIES, -12.0, 1.4)
	sound("hotel_clink", LIES, -14.0, 1.6)
	Captions.say(self, PIECES[piece].done, 5.0)
	await get_tree().create_timer(4.0, false).timeout
	if not work.in_use(): # The next one is brought when the player is ready for it.
		_busy = false
		_new_piece((piece + 1) % PIECES.size())
		return
	var away := create_tween().set_trans(Tween.TRANS_SINE)
	away.tween_property(_node, "position", LIES + Vector3(-0.7, 0.25, -0.1), 0.45)
	away.tween_callback(func() -> void: _new_piece((piece + 1) % PIECES.size()))
	away.tween_property(_node, "position", LIES, 0.45)
	away.tween_callback(func() -> void: _busy = false)
