extends Prop
## A tin fish in a tub of water. Wind it up and it swims in circles.

const LEVEL := 0.806
const RUN := 14.0

var _fish: Node3D
var _tail: Node3D
var _key: Node3D
var _left := 0.0
var _angle := 0.8
var _winding := false


func _ready() -> void:
	var water := part(Shapes.lathe(PackedVector2Array([Vector2(0.308, 0), Vector2(0, 0.0005)]), Blocks.material("#2a8a86 r0.12 a0.8"), 36), Vector3(0, LEVEL, 0))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fish = pivot(Vector3.ZERO)
	_fish.scale = Vector3.ONE * 1.35
	var mesh := ShopMesh.new()
	var red := Color("c8402c")
	mesh.limb([Vector3(-0.062, 0, 0), Vector3(-0.05, 0.002, 0), Vector3(-0.02, 0.005, 0), Vector3(0.015, 0.004, 0), Vector3(0.04, 0.002, 0)], [Vector2(0.006, 0.006), Vector2(0.016, 0.02), Vector2(0.022, 0.032), Vector2(0.017, 0.024), Vector2(0.006, 0.011)] as Array[Vector2], red, 14, Vector3(0, 0, 1), Color("e8a030"))
	for i: int in 4:
		mesh.rod([Vector3(-0.012 + i * 0.013, 0.036 - i * 0.0035, 0.004), Vector3(-0.016 + i * 0.013, 0.01, 0.0235 - i * 0.002)], 0.0016, Color("f6ecd0"), 4)
		mesh.rod([Vector3(-0.012 + i * 0.013, 0.036 - i * 0.0035, -0.004), Vector3(-0.016 + i * 0.013, 0.01, -0.0235 + i * 0.002)], 0.0016, Color("f6ecd0"), 4)
	for side: float in [-1.0, 1.0]:
		mesh.ball(Vector3(0.012, 0.012, 0.006), Vector3(-0.044, 0.011, side * 0.0165), Color("f6ecd0"), Vector3.ZERO, 8)
		mesh.ball(Vector3(0.006, 0.006, 0.004), Vector3(-0.045, 0.011, side * 0.0195), Color("14181a"), Vector3.ZERO, 6)
		mesh.cut(PackedVector2Array([Vector2(0, 0), Vector2(0.026, -0.006), Vector2(0.03, -0.02)]), 0.0015, ShopKit.place(Vector3(-0.016, 0.0, side * 0.022), Vector3(side * 0.9, 0, 0)), Color("e8a030"))
	mesh.cut(PackedVector2Array([Vector2(-0.024, 0.0), Vector2(-0.002, 0.024), Vector2(0.024, 0.0)]), 0.0015, ShopKit.place(Vector3(0.0, 0.032, 0)), Color("e8a030"))
	part(mesh.commit(ShopMesh.finish(0.25, 0.35)), Vector3.ZERO, _fish)
	_tail = pivot(Vector3(0.038, 0.002, 0), _fish)
	var tail := ShopMesh.new()
	tail.cut(PackedVector2Array([Vector2(0, -0.006), Vector2(0.036, -0.026), Vector2(0.026, 0.0), Vector2(0.036, 0.028), Vector2(0, 0.007)]), 0.0015, Transform3D.IDENTITY, Color("e8a030"))
	part(tail.commit(ShopMesh.finish(0.25, 0.35)), Vector3.ZERO, _tail)
	_key = pivot(Vector3(0.006, 0.02, 0.022), _fish)
	var key := ShopMesh.new()
	key.rod([Vector3.ZERO, Vector3(0, 0, 0.018)], 0.002, Color("d9a45a"), 6)
	for side: float in [-1.0, 1.0]:
		key.turned([Vector2(0.005, -0.001), Vector2(0.0095, -0.001), Vector2(0.0095, 0.001), Vector2(0.005, 0.001)], Vector3(side * 0.0085, 0, 0.022), Color("d9a45a"), 12, Vector3(PI / 2.0, 0, 0))
	part(key.commit(ShopMesh.finish(0.28, 1.0)), Vector3.ZERO, _key)
	handle("Wind up the fish", Vector3(0.66, 0.2, 0.66), Vector3(0, 0.86, 0), _wind)
	_place()


func _wind(_player: Player) -> void:
	if _winding:
		return
	_winding = true
	sound("aquarium_wind", _fish.position, -6.0)
	var turn := create_tween()
	turn.tween_property(_key, "rotation:z", _key.rotation.z + TAU * 1.5, 0.5)
	await turn.finished
	_winding = false
	_left = RUN


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	var pace := smoothstep(0.0, 3.0, _left)
	_angle += delta * 1.7 * pace
	_key.rotation.z -= delta * 4.0 * pace
	var time := Time.get_ticks_msec() / 1000.0
	_tail.rotation.y = sin(time * 17.0) * 0.55 * pace
	_fish.rotation.x = sin(time * 17.0) * 0.08 * pace
	_place()


func _place() -> void:
	var out := 0.2 + 0.03 * sin(_angle * 0.37)
	_fish.position = Vector3(cos(_angle) * out, LEVEL + 0.002, sin(_angle) * out)
	_fish.rotation.y = -_angle + PI / 2.0
