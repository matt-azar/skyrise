extends Prop
## Four real pictures of the booth, taken as you sit in it. You are not in them.

const SHOT := Vector2i(320, 240)

var _station: PropStation
var _curtain: Node3D
var _flash: OmniLight3D
var _camera: Camera3D
var _picture: SubViewport
var _count: Label3D
var _busy := false


func _ready() -> void:
	_curtain = pivot(Vector3(0.05, 0.0, 0.44))
	for i: int in 9:
		cylinder(0.045, 1.35, Vector3(i * 0.085, 1.22, 0.015 * (i % 2)), "#7a1c2c r0.9", _curtain)
	_curtain.scale.x = 0.35
	_curtain.position.x = 0.52
	_flash = lamp(Vector3(-0.55, 1.45, 0), Color.WHITE, 0.0, 3.0)
	lamp(Vector3(-0.5, 1.75, 0), Color("fff0d8"), 0.7, 2.0)
	_count = words("", 0.16, Vector3(-0.628, 1.6, 0), Color("ff5040"), "bold")
	_count.rotation.y = PI / 2.0
	_station = station("Take your picture", "[Space]  Start      [Esc]  Step out", Vector3(0.9, 1.6, 0.1), Vector3(0.1, 1.1, 0.5), Vector3(0.42, 1.32, 0), Vector3(-0.6, 1.36, 0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held() and not _busy:
			_take_pictures())
	_station.began.connect(func() -> void: _draw_curtain(1.0, 0.05))
	_station.finished.connect(func() -> void:
		if is_inside_tree():
			_draw_curtain(0.35, 0.52))


func _draw_curtain(wide: float, x: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_curtain, "scale:x", wide, 0.6)
	tween.tween_property(_curtain, "position:x", x, 0.6)
	sound("page", Vector3(0, 1.4, 0.4), -10.0, 0.6)


func _take_pictures() -> void:
	_busy = true
	_picture = SubViewport.new()
	_picture.size = SHOT
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_picture)
	_camera = Camera3D.new()
	_camera.fov = 62
	_picture.add_child(_camera)
	var shots: Array[Image] = []
	for i: int in 4:
		for number: int in [3, 2, 1]:
			_count.text = str(number)
			sound("click", Vector3(-0.6, 1.5, 0), -12.0)
			await get_tree().create_timer(0.55, false).timeout
			if not _station.in_use():
				_end()
				return
		_count.text = ""
		_camera.global_transform = global_transform * Transform3D(Basis.looking_at(Vector3(1, -0.08, 0)), Vector3(-0.56, 1.42, 0))
		if i == 3: # The fourth is taken from the seat, looking at the camera.
			_camera.global_transform = global_transform * Transform3D(Basis.looking_at(Vector3(-1, 0.02, 0.75)), Vector3(0.55, 1.35, -0.2))
		sound("camera_flash", Vector3(-0.6, 1.5, 0), -4.0)
		_flash.light_energy = 1.4
		_picture.render_target_update_mode = SubViewport.UPDATE_ONCE
		await get_tree().process_frame
		await get_tree().process_frame
		shots.append(null if DisplayServer.get_name() == "headless" else _picture.get_texture().get_image())
		create_tween().tween_property(_flash, "light_energy", 0.0, 0.25)
		await get_tree().create_timer(0.7, false).timeout
	_end()
	if _station.in_use():
		var player := _station.player
		_station.leave()
		sound("printer", Vector3(0.3, 0.8, 0.5), -10.0)
		Hands.of(player).take(_strip(shots))
		Captions.say(self, "Four pictures of an empty booth. The last one is from where you were sitting.", 6.0)
		Facts.put("food_court.photographed")


func _end() -> void:
	_busy = false
	_count.text = ""
	_picture.queue_free()


func _strip(shots: Array[Image]) -> Held:
	var strip := Held.new(&"photo_strip", "Photo strip", Vector3(0.055, 0.006, 0.17))
	strip.pose = Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(0.12, -0.05, -0.3))
	box(Vector3(0.055, 0.001, 0.18), Vector3(0, 0.0005, 0), "#f4f2ec r0.3", strip)
	for i: int in shots.size():
		if shots[i] == null or shots[i].is_empty(): # Without a screen, as in tests.
			continue
		var paper := StandardMaterial3D.new()
		shots[i].adjust_bcs(1.0, 1.1, 0.15)
		paper.albedo_texture = ImageTexture.create_from_image(shots[i])
		paper.roughness = 0.35
		paper.emission_enabled = true
		paper.emission_texture = paper.albedo_texture
		paper.emission_energy_multiplier = 0.25
		var quad := QuadMesh.new()
		quad.size = Vector2(0.047, 0.036)
		quad.material = paper
		var picture := part(quad, Vector3(0, 0.0015, -0.064 + i * 0.0415), strip)
		picture.rotation.x = -PI / 2.0
	return strip
