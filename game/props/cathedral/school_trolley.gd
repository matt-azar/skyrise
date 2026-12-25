extends Prop
## The verger's trolley: candles, a bucket and mop, wax, and swept-up paper darts.

const ROLL := 0.22

var _side := 1.0
var _home := Vector3.ZERO
var _busy := false


func _ready() -> void:
	_home = position
	handle("Push the trolley", Vector3(0.5, 0.2, 0.14), Vector3(0, 0.98, 0.46), func(_player: Player) -> void: _push())
	handle("Take a candle", Vector3(0.36, 0.26, 0.34), Vector3(-0.05, 0.42, 0.2), func(player: Player) -> void: Hands.of(player).take(_candle()))
	handle("Take a paper dart", Vector3(0.3, 0.16, 0.36), Vector3(0.02, 0.9, 0.14), func(player: Player) -> void: Hands.of(player).take(CathedralSchoolDart.make()))
	handle("Stir the bucket", Vector3(0.34, 0.3, 0.34), Vector3(0.05, 0.36, -0.2), func(_player: Player) -> void:
		sound("cathedral_school_pour", Vector3(0, 0.4, -0.2), -10.0, 0.8)
		Captions.say(self, CathedralSchoolKit.words().bucket, 4.0))
	for i: int in 4:
		part(CathedralSchoolDart.shape(), Vector3(-0.06 + i * 0.055, 0.935 + (i % 2) * 0.012, 0.13 + (i % 3) * 0.02)).rotation = Vector3(0.3, i * 1.7, 0.15)
	# The mop's head, in the bucket
	part(Shapes.sphere(Vector3(0.17, 0.12, 0.17), Blocks.material("#b9b09a r1"), 10), Vector3(0.12, 0.42, -0.24))


func _push() -> void:
	if _busy:
		return
	_busy = true
	sound("cathedral_school_trolley", Vector3(0, 0.1, 0), -6.0, randf_range(0.95, 1.05))
	var tween := create_tween()
	tween.tween_property(self, "position", _home + basis.z.normalized() * ROLL * _side, 1.3).set_trans(Tween.TRANS_SINE)
	_side = 0.0 if _side > 0.0 else 1.0
	await tween.finished
	_busy = false


func _candle() -> Held:
	var candle := Held.new(&"candle", "Candle", Vector3(0.03, 0.27, 0.03))
	var mesh := MeshInstance3D.new()
	mesh.mesh = Blocks.cylinder_mesh(Vector3(0.024, 0.27, 0.024), "#e8dcbd r0.55")
	mesh.position.y = 0.135
	candle.add_child(mesh)
	return candle
