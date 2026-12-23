extends Prop
## A ship's bell. The name on it has been polished nearly away.

var _bell: Node3D
var _clapper: Node3D
var _rings := 0


func _ready() -> void:
	_bell = pivot(Vector3(0, 0.055, 0.26))
	var mesh := ShopMesh.new()
	mesh.turned([Vector2(0.11, -0.2), Vector2(0.118, -0.195), Vector2(0.112, -0.18), Vector2(0.09, -0.14), Vector2(0.076, -0.09), Vector2(0.07, -0.045), Vector2(0.055, -0.02), Vector2(0.02, -0.01), Vector2(0.014, 0.01), Vector2(0, 0.012)], Vector3.ZERO, Color("d9a45a"), 32)
	mesh.turned([Vector2(0.0, -0.022), Vector2(0.05, -0.03), Vector2(0.066, -0.05), Vector2(0.072, -0.09), Vector2(0.086, -0.14), Vector2(0.11, -0.2)], Vector3.ZERO, Color("6a4a22"), 24)
	for y: float in [-0.165, -0.06]:
		mesh.turned(_band(y), Vector3(0, y, 0), Color("e6b870"), 32)
	part(mesh.commit(ShopMesh.finish(0.2, 1.0)), Vector3.ZERO, _bell)
	words("MARGUERITE\n1931", 0.0095, Vector3(0, -0.105, 0.0875), Color("2a1808"), "serif_bold", _bell).rotation.x = -0.22
	_clapper = pivot(Vector3(0, -0.03, 0), _bell)
	var tongue := ShopMesh.new()
	tongue.rod([Vector3.ZERO, Vector3(0, -0.15, 0)], 0.005, Color("3a3a36"), 6)
	tongue.ball(Vector3.ONE * 0.034, Vector3(0, -0.16, 0), Color("3a3a36"), Vector3.ZERO, 10)
	tongue.limb([Vector3(0, -0.175, 0), Vector3(0.004, -0.26, 0), Vector3(-0.003, -0.36, 0), Vector3(0, -0.4, 0)], [Vector2.ONE * 0.007, Vector2.ONE * 0.008, Vector2.ONE * 0.007, Vector2.ONE * 0.011] as Array[Vector2], Color("d8cba4"), 7)
	tongue.ball(Vector3(0.026, 0.03, 0.026), Vector3(0, -0.4, 0), Color("d8cba4"), Vector3.ZERO, 8)
	part(tongue.commit(ShopMesh.finish(0.6)), Vector3.ZERO, _clapper)
	handle("Ring the bell", Vector3(0.26, 0.5, 0.26), Vector3(0, -0.13, 0.26), _ring)


static func _band(y: float) -> Array[Vector2]:
	var out := 0.101 if y < -0.1 else 0.0715
	return [Vector2(out, 0), Vector2(out + 0.004, 0.003), Vector2(out, 0.006)]


func _ring(_player: Player) -> void:
	_rings += 1
	sound("aquarium_ship_bell", _bell.position, -4.0)
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(_clapper, "rotation:z", 0.5, 0.08)
	for i: int in 5:
		swing.tween_property(_clapper, "rotation:z", 0.32 * pow(0.6, i) * (-1.0 if i % 2 == 0 else 1.0), 0.26)
	swing.tween_property(_clapper, "rotation:z", 0.0, 0.3)
	var rock := create_tween().set_trans(Tween.TRANS_SINE)
	for i: int in 4:
		rock.tween_property(_bell, "rotation:z", 0.06 * pow(0.6, i) * (1.0 if i % 2 == 0 else -1.0), 0.2)
	rock.tween_property(_bell, "rotation:z", 0.0, 0.2)
	if _rings == 8: # Eight bells ends a watch.
		await get_tree().create_timer(2.6, false).timeout
		Captions.say(self, "Eight bells. The watch is over.")
