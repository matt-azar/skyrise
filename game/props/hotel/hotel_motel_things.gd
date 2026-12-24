class_name HotelMotelThing
extends Prop
## The smaller things in room 2508. `thing` says which one this is.

@export_enum("aircon", "phone", "clock", "coffee", "quarters", "swag", "picture", "glass", "toilet", "bucket", "hangers", "curtains") var thing := "aircon"

var on := false

var _handle: Interactable
var _hum: AudioStreamPlayer3D
var _light: OmniLight3D
var _moving: Node3D
var _parts: Array[Node3D] = []
var _voice: Voice
var _line := 0
var _wait := 0.0
var _time := 0.0
var _digits: Label3D


func _ready() -> void:
	set_process(false)
	call(&"_build_" + thing)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	match thing:
		"aircon":
			_handle.prompt = "Turn off the air conditioner" if on else "Turn on the air conditioner"
			if on:
				_hum.play()
			else:
				_hum.stop()
			set_process(on)
		"swag":
			_handle.prompt = "Turn off the lamp" if on else "Turn on the lamp"
			_light.visible = on
			(_parts[0] as MeshInstance3D).material_override = Blocks.material("#e08a2c r0.3 g%s" % ("0.55" if on else "0.05"))
		"glass":
			_moving.visible = not on
			_handle.prompt = "Take the glass" if on else "Take off the paper band"
		"picture":
			_handle.prompt = "Straighten the picture"
			_moving.rotation.z = -0.07 if on else 0.0
			_handle.enabled = on


func _is_near() -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_to(global_position) < 9.0


# --- The air conditioner. Origin at the middle of its back, on the wall.


func _build_aircon() -> void:
	remember()
	on = true
	rounded(Vector3(0.86, 0.46, 0.26), 0.02, Vector3(0, 0, 0.13), "#b9a888 r0.5")
	box(Vector3(0.56, 0.36, 0.012), Vector3(-0.1, 0, 0.262), "#2a231c")
	for i: int in 11:
		var fin := box(Vector3(0.56, 0.006, 0.03), Vector3(-0.1, -0.16 + i * 0.032, 0.27), "#a8977a r0.5")
		fin.rotation.x = 0.5
	box(Vector3(0.2, 0.38, 0.012), Vector3(0.31, 0, 0.262), "#7a5836 r0.4")
	for y: float in [0.09, -0.06]:
		cylinder(0.032, 0.03, Vector3(0.31, y, 0.275), "plastic_black").rotation.x = PI / 2.0
	words("CoolBreeze", 0.022, Vector3(0.31, 0.155, 0.27), Color(0.95, 0.88, 0.7), "script")
	for i: int in 4: # Ribbons tied to the grille show that it blows.
		var tie := pivot(Vector3(-0.3 + i * 0.13, 0.07, 0.285))
		var ribbon := box(Vector3(0.012, 0.002, 0.17), Vector3(0, 0, 0.085), ["#d8541c", "#e8b03a", "#d8541c", "#efe6d2"][i], tie)
		ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tie.rotation.x = 1.5
		_parts.append(tie)
	_hum = loop("loop_hotel_odd_aircon", Vector3(0, 0, 0.3), -13.0, 9.0)
	_handle = handle("", Vector3(0.24, 0.44, 0.1), Vector3(0.31, 0, 0.27), func(_by: Player) -> void:
		on = not on
		sound("click", Vector3(0.3, 0, 0.3), -6.0, 0.8)
		_show())
	handle("Thump it", Vector3(0.6, 0.44, 0.1), Vector3(-0.11, 0, 0.27), func(_by: Player) -> void:
		sound("hotel_odd_thump", Vector3(0, 0, 0.2), -5.0)
		if on: # It behaves for a while.
			_hum.volume_db = -24.0
			_wait = 14.0
		else:
			on = true
			_show())
	_show()


func _process(delta: float) -> void:
	_time += delta
	match thing:
		"aircon":
			for i: int in _parts.size():
				_parts[i].rotation.x = 0.25 + 0.22 * sin(_time * (17.0 + i * 2.3) + i) + 0.12 * sin(_time * 5.0 + i * 2.0)
			_wait -= delta
			if _wait < 0.0 and _hum.volume_db < -13.0:
				_hum.volume_db = -13.0
		"phone":
			_process_phone(delta)
		"clock":
			_wait -= delta
			if _wait < 0.0 and _is_near():
				_wait = 60.0
				_flip()
		"hangers":
			var swing := exp(-_time * 0.7) * 0.4
			for i: int in _parts.size():
				_parts[i].rotation.x = sin(_time * (5.2 + i * 0.35)) * swing
			if _time > 7.0:
				set_process(false)


# --- The telephone. It is off the hook, and it stays that way.


func _build_phone() -> void:
	var beige := "#cdb88f r0.35"
	rounded(Vector3(0.2, 0.05, 0.21), 0.02, Vector3(0, 0.03, 0), beige)
	var slope := rounded(Vector3(0.19, 0.05, 0.13), 0.02, Vector3(0, 0.062, 0.02), beige)
	slope.rotation.x = 0.35
	var dial := pivot(Vector3(0, 0.088, 0.035))
	dial.rotation.x = 0.35
	cylinder(0.047, 0.006, Vector3.ZERO, "#e8dfc8 r0.3", dial)
	for i: int in 10:
		var way := Vector2.from_angle(TAU * i / 12.0 + 0.6)
		cylinder(0.0085, 0.002, Vector3(way.x * 0.035, 0.0035, way.y * 0.035), "#2a231c", dial)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.03, 0.04, 0.04), 0.008, Vector3(side * 0.06, 0.1, -0.06), beige)
	_moving = pivot(Vector3(0.05, 0.03, 0.17))
	_moving.rotation.y = 0.35
	tube([Vector3(-0.085, 0.0, 0), Vector3(-0.06, 0.028, 0), Vector3(0.06, 0.028, 0), Vector3(0.085, 0.0, 0)] as Array[Vector3], 0.015, beige, _moving)
	for side: float in [-1.0, 1.0]:
		cylinder(0.027, 0.03, Vector3(side * 0.085, -0.008, 0), beige, _moving)
	var cord: Array[Vector3] = []
	for i: int in 50:
		var t := i / 49.0
		cord.append(Vector3(-0.1, 0.02, 0.05).lerp(Vector3(-0.035, 0.022, 0.2), t) + Vector3(cos(i * 1.9) * 0.007 - sin(t * PI) * 0.07, absf(sin(i * 1.9)) * 0.009, 0))
	tube(cord, 0.0022, beige)
	_hum = loop("loop_hotel_odd_murmur", _moving.position, -17.0, 5.0)
	_voice = Voice.add_to(self, _moving.position, -8.0)
	_voice.earshot = 4.0
	_handle = handle("", Vector3(0.3, 0.2, 0.36), Vector3(0.0, 0.09, 0.06), func(_by: Player) -> void:
		if _voice.is_speaking():
			_hang_up(true)
			return
		if on:
			_hang_up(false)
		_line = _line % 6 + 1
		_hum.stop()
		_voice.speak("hotel_odd/phone_%d" % _line)
		_handle.prompt = "Hang up")
	_hang_up(false)
	set_process(true)


func _hang_up(now: bool) -> void:
	on = now
	_voice.quiet()
	if now:
		_moving.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.118, -0.06))
		sound("click", Vector3.ZERO, -8.0, 0.7)
		_hum.stop()
		_wait = 12.0
	else:
		_moving.transform = Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.05, 0.03, 0.17))
	_handle.prompt = "Pick up the phone" if now else "Listen"


func _process_phone(delta: float) -> void:
	if on:
		_wait -= delta
		var hotel := Hotel.of(self)
		if _wait < 0.0 and (hotel == null or not hotel.is_watched(global_position + Vector3.UP * 0.12)):
			_hang_up(false)
	elif not _voice.is_speaking():
		if _handle.prompt != "Listen":
			_handle.prompt = "Listen"
		var near := _is_near()
		if near and not _hum.playing:
			_hum.play()
		elif not near and _hum.playing:
			_hum.stop()


# --- A clock with falling numbers. Every minute one falls, and it is 6:10.


func _build_clock() -> void:
	rounded(Vector3(0.24, 0.11, 0.12), 0.02, Vector3(0, 0.055, 0), "#7a4a24 r0.4")
	box(Vector3(0.21, 0.08, 0.006), Vector3(0, 0.056, 0.06), "#0c0b0a r0.2")
	for x: float in [-0.055, 0.045]:
		box(Vector3(0.082, 0.056, 0.004), Vector3(x, 0.056, 0.063), "#1b1918 r0.6")
	words("6", 0.05, Vector3(-0.055, 0.057, 0.0665), Color(0.95, 0.9, 0.8), "sign")
	_digits = words("10", 0.05, Vector3(0.045, 0.057, 0.0665), Color(0.95, 0.9, 0.8), "sign")
	_moving = pivot(Vector3(0.045, 0.056, 0.0675))
	box(Vector3(0.082, 0.028, 0.0015), Vector3(0, 0.014, 0), "#24211f r0.6", _moving)
	_moving.hide()
	box(Vector3(0.004, 0.05, 0.004), Vector3(0.095, 0.056, 0.064), "#ff7a20 g1.5")
	_wait = 14.0
	set_process(true)
	handle("Look at the clock", Vector3(0.26, 0.14, 0.14), Vector3(0, 0.06, 0), func(_by: Player) -> void:
		_flip()
		Captions.say(self, "Ten past six. Checkout is at noon."))


func _flip() -> void:
	_moving.rotation.x = 0.0
	_moving.show()
	var fall := create_tween()
	fall.tween_property(_moving, "rotation:x", PI, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		_moving.hide()
		sound("hotel_odd_flip", Vector3.ZERO, -12.0))


# --- Coffee, quarters and light


func _build_coffee() -> void:
	lathe([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.039, 0.085), Vector2(0.041, 0.087), Vector2(0.036, 0.085), Vector2(0.03, 0.02)], Vector3.ZERO, "#f4efe4 r0.7")
	cylinder(0.036, 0.004, Vector3(0, 0.074, 0), "#2a1408 r0.15")
	box(Vector3(0.05, 0.02, 0.001), Vector3(0, 0.045, 0.036), "#d8541c")
	var steam := ShaderMaterial.new()
	steam.shader = load("res://game/props/hotel/hotel_steam.gdshader") as Shader
	var card := QuadMesh.new()
	card.size = Vector2(0.11, 0.24)
	part(card, Vector3(0, 0.2, 0)).material_override = steam
	handle("Drink the coffee", Vector3(0.12, 0.16, 0.12), Vector3(0, 0.07, 0), func(_by: Player) -> void:
		sound("slurp", Vector3.UP * 0.1, -14.0, 1.2)
		_line += 1
		Captions.say(self, ["Hot. Someone just poured it.", "Still hot. Still full.", "It is good coffee."][mini(_line, 3) - 1]))


func _build_quarters() -> void:
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.075, 0.024), Vector2(0.066, 0.024), Vector2(0.055, 0.008), Vector2(0, 0.008)], Vector3.ZERO, "#d88a2c r0.08 a0.8")
	for i: int in 4:
		var coin := cylinder(0.0121, 0.002, Vector3([-0.02, 0.014, 0.004, -0.004][i], 0.01 + i * 0.002, [0.01, 0.016, -0.02, 0.004][i]), "#b8b8b4 r0.3 m1")
		coin.rotation.x = 0.1 * i
	handle("Take a quarter", Vector3(0.18, 0.1, 0.18), Vector3(0, 0.03, 0), func(by: Player) -> void:
		sound("click", Vector3.ZERO, -12.0, 1.6)
		var coin := Held.new(&"quarter", "Quarter", Vector3(0.03, 0.01, 0.03))
		Blocks.add_mesh(coin, "Coin", Blocks.cylinder_mesh(Vector3(0.0242, 0.0018, 0.0242), "#c4c4c0 r0.3 m1"), Vector3.ZERO)
		coin.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.2, 0.0)), Vector3(0.1, -0.1, -0.24))
		Hands.of(by).take(coin))


## Origin at the hook in the ceiling. The chain swags over from the wall.
func _build_swag() -> void:
	remember()
	on = true
	var chain: Array[Vector3] = []
	for i: int in 13:
		var t := i / 12.0
		chain.append(Vector3(0.62 * (1.0 - t), -0.03 - 0.26 * 4.0 * t * (1.0 - t), 0))
	tube(chain, 0.006, "hotel_brass")
	tube([Vector3(0, -0.02, 0), Vector3(0, -0.62, 0)] as Array[Vector3], 0.006, "hotel_brass")
	_parts.append(lathe([Vector2(0.03, 0.0), Vector2(0.1, 0.02), Vector2(0.16, 0.1), Vector2(0.17, 0.19), Vector2(0.11, 0.3), Vector2(0.03, 0.34)], Vector3(0, -0.96, 0), "#e08a2c"))
	lathe([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.05, 0.05)], Vector3(0, -0.64, 0), "hotel_brass")
	lathe([Vector2(0.0, -0.06), Vector2(0.012, -0.03), Vector2(0.035, 0.0), Vector2(0.03, 0.015)], Vector3(0, -0.965, 0), "hotel_brass")
	for i: int in 8:
		var way := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
		tube([Vector3(0, -0.63, 0) + way * 0.05, Vector3(0, -0.66, 0) + way * 0.115, Vector3(0, -0.77, 0) + way * 0.174, Vector3(0, -0.86, 0) + way * 0.163, Vector3(0, -0.945, 0) + way * 0.1] as Array[Vector3], 0.004, "#3a2412 r0.4")
	_light = lamp(Vector3(0, -0.8, 0), Color(1.0, 0.68, 0.32), 0.9, 3.4)
	_handle = handle("", Vector3(0.4, 0.5, 0.4), Vector3(0, -0.8, 0), func(_by: Player) -> void:
		on = not on
		sound("switch", Vector3(0, -0.8, 0), -10.0)
		_show())
	_show()


# --- The landscape over the bed. It is never straight for long.


func _build_picture() -> void:
	_moving = pivot(Vector3.ZERO)
	rounded(Vector3(1.0, 0.66, 0.03), 0.008, Vector3(0, 0, 0.018), "#5a3416 r0.4", _moving)
	box(Vector3(0.93, 0.59, 0.004), Vector3(0, 0, 0.034), "#c8a860 r0.4", _moving)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.9, 0.56)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/hotel_odd/print.jpg") as Texture2D
	paint.roughness = 0.6
	sheet.material = paint
	part(sheet, Vector3(0, 0, 0.0365), _moving)
	on = true # Crooked.
	_handle = handle("", Vector3(1.0, 0.66, 0.06), Vector3(0, 0, 0.03), func(_by: Player) -> void:
		on = false
		create_tween().tween_property(_moving, "rotation:z", 0.0, 0.3)
		_handle.enabled = false
		_line += 1
		if _line == 2:
			Captions.say(self, "The little bed in the picture has been slept in."))
	_show()
	var clock := Timer.new()
	clock.wait_time = 4.0
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		var hotel := Hotel.of(self)
		if not on and (hotel == null or not hotel.is_watched(global_position)):
			on = true
			_show())
	add_child(clock)


# --- The washroom


func _build_glass() -> void:
	remember()
	var shape: Array[Vector2] = [Vector2(0, 0), Vector2(0.029, 0), Vector2(0.034, 0.1), Vector2(0.032, 0.1), Vector2(0.027, 0.006), Vector2(0, 0.006)]
	lathe(shape, Vector3.ZERO, "#dff0f0 r0.05 a0.35")
	_moving = pivot(Vector3.ZERO)
	lathe([Vector2(0.0335, 0.03), Vector2(0.036, 0.07)] as Array[Vector2], Vector3.ZERO, "#f2eee2 r0.9", _moving)
	lathe([Vector2(0.0345, 0.101), Vector2(0.0, 0.102)] as Array[Vector2], Vector3.ZERO, "#f2eee2 r0.9", _moving)
	words("CLEAN", 0.014, Vector3(0, 0.05, 0.0365), Color(0.12, 0.4, 0.42), "sign", _moving)
	_handle = handle("", Vector3(0.11, 0.15, 0.11), Vector3(0, 0.06, 0), func(by: Player) -> void:
		if not on:
			on = true
			sound("hotel_odd_paper", Vector3.ZERO, -12.0)
			_show()
			return
		var held := Held.new(&"glass", "Glass", Vector3(0.07, 0.1, 0.07))
		held.add_child(lathe(shape, Vector3.ZERO, "#dff0f0 r0.05 a0.35", held).duplicate())
		held.data["water"] = 0.0
		held.verb = "Drink"
		held.on_use = func(drinker: Player) -> void:
			if float(held.data["water"]) <= 0.0:
				Captions.say(drinker, "Empty. There is a tap.")
				return
			held.data["water"] = 0.0
			Sounds.play(drinker, "slurp", Vector3.UP, -14.0, 1.4)
			Captions.say(drinker, "Cold, with a little rust in it.")
		sound("click", Vector3.ZERO, -16.0, 1.8)
		Hands.of(by).take(held))
	_show()


## Origin on the floor at the wall behind it.
func _build_toilet() -> void:
	var china := "#8fb0a4 r0.12" # Seafoam, to match nothing.
	lathe([Vector2(0.11, 0), Vector2(0.1, 0.12), Vector2(0.17, 0.33), Vector2(0.19, 0.37), Vector2(0.15, 0.37), Vector2(0.09, 0.25), Vector2(0, 0.22)], Vector3(0, 0, 0.42), china).scale.z = 1.2
	rounded(Vector3(0.44, 0.32, 0.18), 0.03, Vector3(0, 0.55, 0.11), china)
	rounded(Vector3(0.46, 0.03, 0.2), 0.012, Vector3(0, 0.725, 0.11), china)
	box(Vector3(0.05, 0.012, 0.012), Vector3(-0.15, 0.64, 0.21), "chrome")
	cylinder(0.12, 0.004, Vector3(0, 0.27, 0.42), "#a8c8cc r0.05")
	Blocks.add_shape(self, "Solid", Vector3(0.44, 0.74, 0.62), Vector3(0, 0.37, 0.33))
	var strip := rounded(Vector3(0.4, 0.002, 0.07), 0.001, Vector3(0, 0.378, 0.42), "#f2eee2 r0.9")
	var label := words("SAFE TO SIT", 0.026, Vector3(0, 0.3805, 0.42), Color(0.12, 0.4, 0.42), "sign")
	label.rotation.x = -PI / 2.0
	handle("Flush", Vector3(0.5, 0.45, 0.3), Vector3(0, 0.62, 0.2), func(_by: Player) -> void:
		strip.hide()
		label.hide()
		sound("click", Vector3(0, 0.6, 0.2), -10.0, 0.6)
		var rush := loop("loop_hotel_odd_stream", Vector3(0, 0.4, 0.3), -4.0, 9.0)
		rush.pitch_scale = 0.7
		rush.play()
		var fade := create_tween()
		fade.tween_interval(1.6)
		fade.tween_property(rush, "volume_db", -44.0, 3.0)
		fade.parallel().tween_property(rush, "pitch_scale", 1.6, 3.0)
		fade.tween_callback(rush.queue_free))


func _build_bucket() -> void:
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.09, 0.17), Vector2(0.094, 0.175), Vector2(0.084, 0.17), Vector2(0.07, 0.01), Vector2(0, 0.01)]
	var build := func(parent: Node3D) -> void:
		lathe(outline, Vector3.ZERO, "#6a3a1a r0.4", parent)
		lathe([Vector2(0.0835, 0.05), Vector2(0.0875, 0.1)] as Array[Vector2], Vector3.ZERO, "#d88a2c r0.4", parent)
	_moving = pivot(Vector3.ZERO)
	build.call(_moving)
	_handle = handle("Take the ice bucket", Vector3(0.24, 0.24, 0.24), Vector3(0, 0.1, 0), func(by: Player) -> void:
		if not _moving.visible:
			if Hands.has(self, "ice_bucket"):
				Hands.of(by).discard()
				_moving.show()
			return
		_moving.hide()
		var held := Held.new(&"ice_bucket", "Ice bucket", Vector3(0.19, 0.18, 0.19))
		held.data["ice"] = 0
		build.call(held)
		held.pose.origin = Vector3(0.22, -0.4, -0.5)
		Hands.of(by).take(held))


## Hangers that can't be stolen. Origin at the middle of the rail.
func _build_hangers() -> void:
	for i: int in 5:
		var hook := pivot(Vector3(-0.36 + i * 0.15 + 0.02 * sin(i * 4.0), 0, 0))
		hook.rotation.y = 0.12 * sin(i * 2.6)
		tube([Vector3(0, 0, 0), Vector3(0, -0.07, 0), Vector3(0, -0.1, 0.03), Vector3(0, -0.17, 0.2), Vector3(0, -0.19, 0.2), Vector3(0, -0.19, -0.2), Vector3(0, -0.17, -0.2), Vector3(0, -0.1, -0.03), Vector3(0, -0.07, 0)] as Array[Vector3], 0.006, "#8a5a30 r0.5", hook)
		_parts.append(hook)
	handle("Push the hangers", Vector3(0.9, 0.3, 0.45), Vector3(0, -0.1, 0), func(_by: Player) -> void:
		_time = 0.0
		sound("hotel_odd_blinds", Vector3.ZERO, -16.0, 0.6)
		set_process(true))


## Heavy orange curtains either side of the window, which only hang there.
func _build_curtains() -> void:
	for side: float in [-1.0, 1.0]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material("#b8501c r0.95"))
		var steps := 40
		for i: int in steps + 1:
			var x := side * 1.5 + (float(i) / steps - 0.5) * 0.46
			for y: float in [2.32, 0.1]:
				tool.add_vertex(Vector3(x, y, 0.07 + 0.032 * sin(i * 0.95) * (1.0 if y > 1.0 else 1.35)))
		for i: int in steps:
			for k: int in [0, 2, 1, 1, 2, 3]:
				tool.add_index(i * 2 + k)
		tool.generate_normals()
		var cloth := part(tool.commit(), Vector3.ZERO)
		((cloth.mesh as ArrayMesh).surface_get_material(0) as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	tube([Vector3(-1.82, 2.34, 0.07), Vector3(1.82, 2.34, 0.07)] as Array[Vector3], 0.012, "hotel_brass")
