extends Prop
## Hourglasses to turn over. The last one fills from the bottom.

const Stock := preload("res://game/props/mall/east16/stock.gd")
## Seconds, height, sand, and whether it runs up.
const GLASSES: Array[Array] = [[15.0, 0.2, "#d86c9c r0.9", false], [60.0, 0.27, "#f0b040 r0.9", false], [180.0, 0.35, "#1f8a86 r0.9", false], [30.0, 0.24, "#f6efe0 r0.9", true]]
const DONE: Array[String] = ["Fifteen seconds.", "One minute.", "Three minutes. You stood here for all of them.", "It has finished filling the top."]

@export var top := 0.86

## How much is in the upper half.
var upper: Array[float] = []

var _frames: Array[Node3D] = []
var _sands: Array[Array] = []
var _streams: Array[Node3D] = []
var _busy: Array[bool] = []
var _flipped: Array[bool] = []


func _ready() -> void:
	for i: int in GLASSES.size():
		var tall := float(GLASSES[i][1])
		var wide := tall * 0.3
		var frame := pivot(Vector3((i - 1.5) * 0.3, top + tall / 2 + 0.012, 0))
		var glass := lathe([Vector2(wide * 0.92, -tall / 2), Vector2(wide, -tall * 0.36), Vector2(wide * 0.62, -tall * 0.13), Vector2(0.007, 0), Vector2(wide * 0.62, tall * 0.13), Vector2(wide, tall * 0.36), Vector2(wide * 0.92, tall / 2)], Vector3.ZERO, "glass", frame)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material("walnut"))
		for side: float in [-1.0, 1.0]:
			tool.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(0, -0.009), Vector2(wide + 0.016, -0.009), Vector2(wide + 0.016, 0.009), Vector2(0, 0.009)]), null, 24)), 0, Transform3D(Basis.IDENTITY, Vector3(0, side * (tall / 2 + 0.004), 0)))
		for k: int in 3:
			var post := Vector3(cos(TAU * k / 3.0 + 0.5), 0, sin(TAU * k / 3.0 + 0.5)) * (wide + 0.006)
			tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([post - Vector3.UP * tall / 2, post + Vector3.UP * tall / 2]), 0.004, null, 6)), 0, Transform3D.IDENTITY)
		part(tool.commit(), Vector3.ZERO, frame)
		_frames.append(frame)
		var cone: Array[Vector2] = [Vector2(0.004, 0), Vector2(wide * 0.56, tall * 0.16), Vector2(wide * 0.9, tall * 0.34), Vector2(0, tall * 0.35)]
		var heap: Array[Vector2] = [Vector2(wide * 0.88, 0), Vector2(wide * 0.94, tall * 0.12), Vector2(wide * 0.5, tall * 0.26), Vector2(0, tall * 0.36)]
		var home := frame.position
		_sands.append([lathe(cone, home + Vector3(0, 0.004, 0), GLASSES[i][2]), lathe(heap, home - Vector3(0, tall / 2 - 0.006, 0), GLASSES[i][2])])
		_streams.append(cylinder(0.0022, tall * 0.44, home - Vector3(0, tall * 0.22, 0), GLASSES[i][2]))
		upper.append(1.0 if GLASSES[i][3] else 0.0)
		_busy.append(false)
		_flipped.append(false)
		handle("Turn it over", Vector3(wide * 2.6, tall + 0.03, wide * 2.6), home, func(_player: Player) -> void: flip(i))
		_level(i)


func flip(i: int) -> void:
	if _busy[i]:
		return
	_busy[i] = true
	for sand: MeshInstance3D in _sands[i]:
		sand.visible = false
	_streams[i].visible = false
	sound("mall_sand", _frames[i].position, -8.0)
	_flipped[i] = not _flipped[i]
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_frames[i], "rotation:z", PI if _flipped[i] else 0.0, 0.5)
	await tween.finished
	upper[i] = 1.0 - upper[i]
	_busy[i] = false
	_level(i)


func _process(delta: float) -> void:
	for i: int in GLASSES.size():
		var up: bool = GLASSES[i][3]
		var end := 1.0 if up else 0.0
		if _busy[i] or upper[i] == end:
			continue
		upper[i] = move_toward(upper[i], end, delta / float(GLASSES[i][0]))
		if Stock.near(self, 10.0):
			_level(i)
		if upper[i] == end:
			_level(i)
			if Stock.near(self, 3.5):
				Captions.say(self, DONE[i])


func _level(i: int) -> void:
	var high := pow(upper[i], 0.4)
	var low := pow(1.0 - upper[i], 0.5)
	var top_sand := _sands[i][0] as MeshInstance3D
	var heap := _sands[i][1] as MeshInstance3D
	top_sand.visible = upper[i] > 0.002
	top_sand.scale = Vector3.ONE * maxf(high, 0.01)
	heap.visible = upper[i] < 0.998
	heap.scale = Vector3(lerpf(0.5, 1.0, low), maxf(low, 0.01), lerpf(0.5, 1.0, low))
	_streams[i].visible = upper[i] != (1.0 if GLASSES[i][3] else 0.0)
