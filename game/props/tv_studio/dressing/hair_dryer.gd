extends Prop
## A hand dryer in its holster. Take it down and it blows on whatever is ahead.


func _ready() -> void:
	var hung := pivot(Vector3(0, 0.1, 0.03))
	hung.rotation = Vector3(-PI / 2.0 + 0.25, 0, 0)
	_build(hung)
	handle("Take the hair dryer", Vector3(0.14, 0.26, 0.2), Vector3(0, 0.08, 0.05), func(player: Player) -> void:
		if Hands.has(self, "hair_dryer"):
			Hands.of(player).discard()
			return
		var held := Held.new(&"hair_dryer", "Hair dryer", Vector3(0.09, 0.2, 0.2))
		_build(pivot(Vector3(0, 0.13, 0), held))
		held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.12, 0)), Vector3(0.2, -0.33, -0.42))
		held.verb = "Switch on"
		var wind := Wind.new()
		wind.held = held
		held.add_child(wind)
		held.on_use = func(by: Player) -> void: wind.toggle(by)
		Hands.of(player).take(held)
		hung.hide()
		held.tree_exited.connect(func() -> void:
			if is_inside_tree():
				hung.show()))


func _build(on: Node3D) -> void:
	var barrel := lathe([Vector2(0, 0), Vector2(0.03, 0.002), Vector2(0.042, 0.02), Vector2(0.044, 0.06), Vector2(0.034, 0.13), Vector2(0.03, 0.18), Vector2(0.025, 0.18), Vector2(0.025, 0.1)], Vector3(0, 0, 0.07), "#c9652a r0.3", on)
	barrel.rotation.x = -PI / 2.0
	var ring := lathe([Vector2(0.0315, 0), Vector2(0.0315, 0.02)], Vector3(0, 0, -0.09), "chrome", on)
	ring.rotation.x = -PI / 2.0
	var grip := rounded(Vector3(0.03, 0.12, 0.042), 0.012, Vector3(0, -0.085, 0.03), "#e2d8c2 r0.35", on)
	grip.rotation.x = 0.16
	rounded(Vector3(0.012, 0.028, 0.008), 0.003, Vector3(0, -0.055, 0.006), "#14213d r0.3", on)


class Wind extends Node3D:
	var held: Held
	var on := false
	var _hum: AudioStreamPlayer3D
	var _next := 0.0

	func toggle(by: Player) -> void:
		on = not on
		held.verb = "Switch off" if on else "Switch on"
		Sounds.play(by.camera, "click", Vector3(0.1, -0.2, -0.4), -10.0)
		if _hum == null:
			_hum = AudioStreamPlayer3D.new()
			_hum.stream = Sounds.stream("loop_tv_makeup_dryer")
			_hum.bus = Sounds.ROOM_BUS
			_hum.volume_db = -14.0
			_hum.max_distance = 18.0
			add_child(_hum)
		if on:
			_hum.play()
		else:
			_hum.stop()
		Hands.of(by).describe()

	func _process(delta: float) -> void:
		if not on:
			return
		if _hum != null and not _hum.playing: # It was put down or picked up.
			_hum.play()
		_next -= delta
		if _next <= 0.0:
			_next = 0.12
			get_tree().call_group(&"tv_blown", &"blow", global_position, -global_basis.z.normalized())
