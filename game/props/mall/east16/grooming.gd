extends Prop
## A grooming table with something patient standing on it. The brush finds its
## outline, the hair comes away, and the scale says how heavy it is.

const HINT := "Hold [A] and [D]  Brush back and forth     [Esc]  Leave"
const ENOUGH := 9.0 # Meters of brushing.

@export var top := 0.9

var brushed := 0.0
var customers := 0

var _station: PropStation
var _brush: Node3D
var _home := Vector3(-0.42, 0, 0.2)
var _x := -0.3
var _was := 0.0
var _scale: Label3D
var _hair: MeshInstance3D
var _tufts: MultiMesh
var _falling: Array[Dictionary] = []
var _weight := 0.0
var _clock := 0.0


func _ready() -> void:
	remember()
	_brush = pivot(Vector3(_home.x, top + 0.02, _home.z))
	rounded(Vector3(0.15, 0.022, 0.06), 0.01, Vector3(0, 0.03, 0), "#d86c9c r0.35", _brush)
	box(Vector3(0.13, 0.022, 0.045), Vector3(0, 0.01, 0), "#e8e2d2 r0.9", _brush)
	tube([Vector3(0.07, 0.03, 0), Vector3(0.18, 0.036, 0)], 0.011, "#d86c9c r0.35", _brush)
	_scale = words("0.0", 0.055, Vector3(0, top - 0.09, 0.336), Color("58ff9a"), "terminal")
	_hair = part(Shapes.sphere(Vector3.ONE, Blocks.material("#b98a5a r1"), 12), Vector3(0.46, top + 0.02, 0.16))
	_tufts = MultiMesh.new()
	_tufts.transform_format = MultiMesh.TRANSFORM_3D
	_tufts.mesh = Shapes.sphere(Vector3(0.034, 0.009, 0.02), Blocks.material("#b98a5a r1"), 6)
	_tufts.instance_count = 20
	var node := MultiMeshInstance3D.new()
	node.multimesh = _tufts
	node.custom_aabb = AABB(Vector3(-0.8, 0, -0.6), Vector3(1.6, 2, 1.4))
	add_child(node)
	_station = station("Brush whoever this is", HINT, Vector3(1.0, 0.6, 0.6), Vector3(0, top + 0.25, 0.05), Vector3(0, top + 0.72, 1.12), Vector3(0, top + 0.2, 0))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	handle("Read the scale", Vector3(0.26, 0.12, 0.08), Vector3(0, top - 0.09, 0.34), _weigh)
	for i: int in 20:
		_tufts.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
	_grow()


func capture() -> int:
	return customers


func restore(state: Variant) -> void:
	customers = int(state)


## How high the back is at x, from tail to ears.
func _outline(x: float) -> float:
	var back := 0.3 + 0.025 * cos(x * 7.0)
	if x > 0.17:
		back += 0.15 * smoothstep(0.17, 0.27, x)
	if x > 0.34:
		back -= 0.3 * smoothstep(0.34, 0.4, x)
	if x < -0.28:
		back -= 0.2 * smoothstep(-0.28, -0.38, x)
	return back


func _begin() -> void:
	brushed = 0.0
	_x = -0.25
	sound("museum_cloth", Vector3(0, top, 0), -10.0)
	Captions.say(self, "Something shifts its weight and holds still.")


func _end() -> void:
	_brush.transform = Transform3D(Basis.IDENTITY, Vector3(_home.x, top + 0.02, _home.z))


func _weigh(_player: Player) -> void:
	sound("mall_blip", Vector3(0, top, 0.3), -20.0, 1.4)
	Captions.say(self, "%.1f pounds. The table is empty." % (11.4 + customers * 7.3))
	_weight = 11.4 + customers * 7.3


func _process(delta: float) -> void:
	_fall(delta)
	if not _station.in_use():
		if _weight > 0.0:
			_weight = move_toward(_weight, 0.0, delta * 6.0)
			_scale.text = "%.1f" % _weight
		return
	_clock += delta
	_weight = lerpf(_weight, 11.4 + customers * 7.3 + sin(_clock * 2.3) * 0.2, 1.0 - exp(-5.0 * delta))
	_scale.text = "%.1f" % _weight
	var push := _station.stick().x
	var before := _x
	_x = clampf(_x + push * delta * 0.85, -0.36, 0.38)
	var moved := absf(_x - before)
	var lift := 0.0 if push != 0.0 else 0.03
	var slope := atan2(_outline(_x + 0.03) - _outline(_x - 0.03), 0.06)
	_brush.position = _brush.position.lerp(Vector3(_x, top + _outline(_x) + lift, 0.04), 1.0 - exp(-14.0 * delta))
	_brush.rotation = Vector3(0, 0, slope * 0.8)
	if signf(push) != _was and push != 0.0:
		_was = signf(push)
		sound("mall_brush", _brush.position, -7.0, randf_range(0.9, 1.15))
		_shed()
	if brushed < ENOUGH:
		brushed += moved
		_grow()
		if brushed >= ENOUGH:
			_finish_off()


func _shed() -> void:
	for i: int in 3:
		if _falling.size() < 20:
			_falling.append({"at": _brush.position + Vector3(randf_range(-0.05, 0.05), 0, 0.05), "turn": randf() * TAU, "life": 2.4})


func _fall(delta: float) -> void:
	if _falling.is_empty():
		return
	for tuft: Dictionary in _falling:
		tuft.life -= delta
		var at: Vector3 = tuft.at
		at.y = maxf(at.y - delta * 0.3, top + 0.006)
		at.x += sin(tuft.life * 5.0 + tuft.turn) * delta * 0.12
		tuft.at = at
	_falling = _falling.filter(func(tuft: Dictionary) -> bool: return tuft.life > 0.0)
	for i: int in 20:
		var shown := i < _falling.size()
		_tufts.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _falling[i].turn), _falling[i].at) if shown else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))


## The heap of hair at the end of the table.
func _grow() -> void:
	var size := 0.03 + 0.15 * sqrt(clampf(brushed / ENOUGH, 0.0, 1.0))
	_hair.scale = Vector3(size * 1.2, size * 0.75, size)
	_hair.position.y = top + size * 0.3


func _finish_off() -> void:
	customers += 1
	sound("mall_jingle", Vector3(0, top + 0.3, 0), -8.0)
	sound("mall_flap", Vector3(0, top + 0.1, 0), -16.0, 1.6)
	Captions.say(self, "It shakes itself, and gets down. The scale goes back to nothing.")
	var by := _station.player
	_station.leave()
	var bow := Held.new(&"bow", "Bow for best behavior", Vector3(0.1, 0.05, 0.06))
	for side: float in [-1.0, 1.0]:
		part(Shapes.sphere(Vector3(0.05, 0.034, 0.022), Blocks.material("#a83c50 r0.6")), Vector3(side * 0.026, 0.02, 0), bow).rotation.z = side * 0.35
		tube([Vector3(0, 0.02, 0), Vector3(side * 0.02, -0.015, 0.004)], 0.005, "#a83c50 r0.6", bow)
	ball(0.011, Vector3(0, 0.02, 0.006), "#d86c9c r0.5", bow)
	bow.pose = Transform3D(Basis.IDENTITY, Vector3(0.16, -0.17, -0.38))
	bow.verb = "Admire"
	bow.on_use = func(player: Player) -> void: Captions.say(player, "It was left on the table, neatly, as payment.")
	Hands.of(by).take(bow)
	brushed = 0.0
