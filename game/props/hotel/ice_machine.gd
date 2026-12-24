extends Prop
## An ice machine in its own alcove at the end of the hall. Take a bucket, or
## bring one, and hold it under the spout.

var filling := false

var _motor: AudioStreamPlayer3D
var _lamp: MeshInstance3D


func _ready() -> void:
	words("EVERCOLD", 0.075, Vector3(0, 1.6, 0.318), Color(0.55, 0.12, 0.12), "script")
	words("Ice for guests", 0.036, Vector3(0, 1.42, 0.318), Color(0.2, 0.16, 0.1), "serif")
	_lamp = ball(0.014, Vector3(0.3, 1.43, 0.312), "#8affb0 g2")
	_bucket(self).position = Vector3(-0.16, 1.785, 0.02)
	_bucket(self).position = Vector3(0.12, 1.785, 0.05)
	rounded(Vector3(0.12, 0.05, 0.03), 0.01, Vector3(0, 1.3, 0.1), "#8a2420 r0.3")
	_motor = loop("loop_freezer", Vector3(0, 0.5, 0), -20.0, 6.0)
	_motor.autoplay = true
	_motor.play()
	handle("Take an ice bucket", Vector3(0.62, 0.24, 0.4), Vector3(0, 1.88, 0.1), func(player: Player) -> void:
		sound("hotel_flap", Vector3(0, 1.8, 0), -14.0, 1.5)
		Hands.of(player).take(make_bucket()))
	handle("Get some ice", Vector3(0.6, 0.46, 0.3), Vector3(0, 1.11, 0.12), _on_used)


func make_bucket() -> Held:
	var held := Held.new(&"ice_bucket", "Ice bucket", Vector3(0.19, 0.2, 0.19))
	held.data = {"ice": false}
	_bucket(held)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.22, -0.42, -0.55))
	return held


func _on_used(_player: Player) -> void:
	if filling:
		return
	var held := Hands.carried(self)
	filling = true
	(_lamp as MeshInstance3D).material_override = Blocks.material("#ff9050 g2")
	sound("ice_drop", Vector3(0, 1.0, 0.1), -4.0)
	var has_bucket := held != null and held.id == &"ice_bucket"
	if not has_bucket:
		_spill()
	await get_tree().create_timer(1.3, false).timeout
	filling = false
	_lamp.material_override = null
	if has_bucket and is_instance_valid(held) and not held.data.ice:
		held.data.ice = true
		held.title = "Bucket of ice"
		for i: int in 16:
			var cube := rounded(Vector3.ONE * 0.034, 0.006, Vector3(cos(i * 2.4) * 0.055 * sqrt(i / 16.0) * 1.3, 0.16 + (i % 3) * 0.012, sin(i * 2.4) * 0.055 * sqrt(i / 16.0) * 1.3), "#dff0ff r0.08 a0.75", held)
			cube.rotation = Vector3(i, i * 2, i * 3)
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if Hands.of(player).item == held:
			Hands.of(player).describe()
		fact("hotel_ice_machine")


## Three cubes rattle down onto the grille and melt away.
func _spill() -> void:
	for i: int in 3:
		var cube := rounded(Vector3.ONE * 0.034, 0.006, Vector3((i - 1) * 0.05, 1.22, 0.02), "#dff0ff r0.08 a0.75")
		var to := Vector3((i - 1) * 0.11, 0.9, 0.06 + i * 0.03)
		var tween := cube.create_tween()
		tween.tween_interval(i * 0.12)
		tween.tween_property(cube, "position", to, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(cube, "rotation", Vector3(i, 2, 1), 0.28)
		tween.tween_interval(14.0)
		tween.tween_property(cube, "scale", Vector3(1.4, 0.02, 1.4), 9.0)
		tween.tween_callback(cube.queue_free)


func _bucket(parent: Node3D) -> Node3D:
	var root := pivot(Vector3.ZERO, parent)
	lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.092, 0.17), Vector2(0.097, 0.175), Vector2(0.097, 0.185), Vector2(0.086, 0.185), Vector2(0.066, 0.02), Vector2(0, 0.02)], Vector3.ZERO, "chrome", root)
	lathe([Vector2(0.078, 0), Vector2(0.084, 0), Vector2(0.085, 0.01), Vector2(0.079, 0.01)], Vector3(0, 0.08, 0), "hotel_gold", root)
	return root
