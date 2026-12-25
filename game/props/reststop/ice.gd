extends Prop
## The ice machine under the stairs. It hums, drops a load now and then, and
## fills a bucket.

var _lid: Node3D
var _open := false
var _next := 20.0
var _handle: Interactable


func _ready() -> void:
	_lid = pivot(Vector3(0, 1.0, 0.36))
	rounded(Vector3(0.74, 0.42, 0.03), 0.01, Vector3(0, -0.2, 0), "#c4ccce r0.35 m0.6", _lid)
	box(Vector3(0.4, 0.025, 0.04), Vector3(0, -0.36, 0.03), "#1a1d1e r0.5", _lid)
	for i: int in 26:
		var cube := rounded(Vector3.ONE * 0.05, 0.008, Vector3(-0.3 + 0.12 * (i % 6) + 0.02 * sin(i * 4.0), 0.66 + 0.02 * sin(i * 2.7), 0.08 + 0.05 * (i / 6)), "#d8f0f2 r0.05 a0.6")
		cube.rotation = Vector3(i, i * 2.0, 0)
		cube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_handle = handle("Open the ice bin", Vector3(0.76, 0.5, 0.14), Vector3(0, 0.82, 0.4), _use)
	loop("loop_freezer", Vector3(0, 0.6, 0), -13.0, 10.0).play()


func _use(player: Player) -> void:
	if not _open:
		_swing(true)
		return
	var held := Hands.carried(self)
	if held != null and held.id == &"reststop_bucket" and not bool(held.data.get("ice", false)):
		(held.get_node(^"Ice") as Node3D).show()
		held.data["ice"] = true
		held.title = "Bucket of ice"
		held.verb = "Rattle"
		held.on_use = func(_player: Player) -> void: Sounds.play(player.camera, "ice", Vector3(0, -0.3, -0.4), -8.0, randf_range(0.95, 1.1))
		Hands.of(player).describe()
		sound("reststop_ice", Vector3(0, 0.7, 0.3), -6.0)
	elif held == null:
		sound("crunch", Vector3(0, 0.8, 0.4), -10.0, 1.3)
		Captions.say(self, "You take an ice cube. There are ice buckets in the rooms.")
	else:
		_swing(false)


func _swing(now: bool) -> void:
	_open = now
	sound("cupboard_open" if now else "cupboard_close", Vector3(0, 0.9, 0.4), -8.0)
	create_tween().tween_property(_lid, "rotation:x", -1.7 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_handle.prompt = "Open the ice bin" if not _open else ("Fill the bucket" if Hands.has(self, "reststop_bucket") else "Take some ice")
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(40.0, 110.0)
		sound("reststop_ice", Vector3(0, 0.6, 0), -13.0, 0.75)
	if _open:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player != null and player.global_position.distance_to(global_position) > 3.5:
			_swing(false)
