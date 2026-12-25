class_name HospitalTheaterLantern
extends Prop
## The magic lantern. Open the gas, give it oxygen until the lime is white, then slide
## the plates through and focus. A mirror swings up before the lens and throws the light
## at the ceiling instead, to be steered by hand. The origin is on the pit's floor, the
## light goes toward -Z, and whoever works it stands at +Z.

const FOLDER := "res://art/textures/hospital_theater/"
## The first ones are for the lecture, in order. "clear" is plain glass.
const PLATES: Array[Array] = [
	["eye", "The eye", 0.25], ["poppy", "The poppy", -0.35], ["hedgehog", "The hedgehog", 0.45], ["owls", "Two owls", -0.2],
	["moon", "The moon, 1871", 0.5], ["clear", "Clear glass", 0.0], ["moths", "Underwings", -0.45], ["passion", "Passion flower", 0.3],
	["orchid", "Butterfly orchid", -0.3], ["snowy_owl", "The snowy owl", 0.15],
]
const LENS := Vector3(0, 1.35, -0.44)
const MIRROR := Vector3(0, 1.35, -0.55)
const CEILING := 4.85 # Over the pit's floor.
const SHARP := 0.13
const EYE := Vector3(0.62, 2.16, 1.15)
const LOOK := Vector3(0, 2.05, -3.4)
const EYE_UP := Vector3(0.0, 1.5, 1.05)
const LOOK_UP := Vector3(0, 4.85, -0.75)
const BRASS := "#b58a3e r0.25 m0.9"

## "cold", "gas" (a yellow flame), "white".
var state := "cold"
var plate := 0
var focus := 0.0
var is_mirror_up := false

var _heat := 0.0
var _aim := Vector2(2.6, -1.3) # On the ceiling, from under the middle of the glass.
var _found := 0.0 # Seconds the beam has rested on the moon.
var _slide := 0.0
var _coming := -1
var _tween: Tween
var _station: PropStation
var _view_tween: Tween
var _roar: AudioStreamPlayer3D
var _beam: MeshInstance3D
var _beam_material: ShaderMaterial
var _spot: SpotLight3D
var _glow: OmniLight3D
var _ruby: MeshInstance3D
var _lime: MeshInstance3D
var _lens_tube: Node3D
var _mirror: Node3D
var _carrier: Node3D
var _halo: MeshInstance3D
var _halo_material: ShaderMaterial
var _screen: HospitalTheaterScreen
var _house: HospitalTheater
var _pictures: Dictionary[String, Texture2D] = {}


func _ready() -> void:
	remember()
	_lens_tube = pivot(LENS)
	for piece: Array in [[0.052, 0.12, 0.10], [0.044, 0.10, 0.02], [0.058, 0.02, -0.03]]:
		cylinder(piece[0], piece[1], Vector3(0, 0, piece[2]), BRASS, _lens_tube).rotation.x = PI / 2.0
	part(Shapes.sphere(Vector3(0.082, 0.082, 0.03), Blocks.material("#9fb4c8 r0.03 m0.3")), Vector3(0, 0, -0.036), _lens_tube)
	cylinder(0.014, 0.05, Vector3(0.075, 0, 0.09), BRASS, _lens_tube).rotation.z = PI / 2.0 # The focusing knob.
	cylinder(0.024, 0.014, Vector3(0.105, 0, 0.09), BRASS, _lens_tube).rotation.z = PI / 2.0
	_carrier = pivot(Vector3(0, 1.35, -0.245))
	rounded(Vector3(0.46, 0.13, 0.016), 0.004, Vector3.ZERO, "#4a2a18 r0.35", _carrier)
	for side: float in [-1.0, 1.0]:
		cylinder(0.05, 0.002, Vector3(side * 0.13, 0, 0.0085), "#20222a r0.1", _carrier).rotation.x = PI / 2.0
		rounded(Vector3(0.012, 0.05, 0.02), 0.004, Vector3(side * 0.236, 0, 0), BRASS, _carrier)
	_ruby = box(Vector3(0.004, 0.07, 0.07), Vector3(0.152, 1.36, 0.07), "#5a0c08 r0.1")
	_lime = cylinder(0.02, 0.05, Vector3(0, 1.62, 0.05), "#fff4e0 r0.8") # What shows in the cowl.
	_mirror = pivot(MIRROR + Vector3(0, -0.085, 0.0))
	rounded(Vector3(0.15, 0.19, 0.008), 0.003, Vector3(0, 0.095, 0.006), "#4a2a18 r0.35", _mirror)
	box(Vector3(0.13, 0.17, 0.002), Vector3(0, 0.095, 0.0115), "#c8d2da r0.02 m1", _mirror)
	var halo_mesh := QuadMesh.new()
	_halo_material = ShaderMaterial.new()
	_halo_material.shader = load("res://game/props/hospital/theater_flame.gdshader") as Shader
	halo_mesh.material = _halo_material
	_halo = part(halo_mesh, Vector3(0, 1.44, 0.05))
	_halo.scale = Vector3.ONE * 0.5
	var cone := CylinderMesh.new()
	cone.height = 1.0
	cone.bottom_radius = 0.035
	cone.top_radius = 0.42
	cone.radial_segments = 40
	cone.rings = 6
	cone.cap_top = false
	cone.cap_bottom = false
	_beam_material = ShaderMaterial.new()
	_beam_material.shader = load("res://game/props/hospital/theater_beam.gdshader") as Shader
	cone.material = _beam_material
	_beam = part(cone, Vector3.ZERO)
	_beam.extra_cull_margin = 4.0
	_spot = SpotLight3D.new()
	_spot.light_color = Color("fff0d4")
	_spot.spot_angle = 7.6
	_spot.spot_range = 8.0
	_spot.spot_attenuation = 0.2
	_spot.light_energy = 9.0
	_spot.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(_spot)
	_glow = lamp(Vector3(0, 2.0, -2.2), Color("fff0d8"), 0.7, 5.5)
	_roar = loop("loop_hospital_theater_lime", LENS, -19.0, 9.0)
	_station = station("Work the magic lantern", "", Vector3(0.6, 0.62, 0.72), Vector3(0, 1.4, 0.0), EYE, LOOK)
	_station.field_of_view = 62.0
	_station.pressed.connect(_press)
	_station.began.connect(func() -> void:
		set_process(true)
		_hint()
		_look(true))
	_station.finished.connect(func() -> void: set_process(false))
	set_process(false)
	FloorManager.when_complete(func() -> void:
		_house = HospitalTheater.of(self)
		_screen = HospitalTheaterScreen.of(self)
		if _house != null:
			_house.lantern = self
			_house.lit_up.connect(func(_now: bool) -> void: _show())
		_put_in(plate)
		_show())
	_show()


# --- What the lecture asks


func is_white() -> bool:
	return state == "white"


func shows_sharp(id: String) -> bool:
	return is_white() and _coming < 0 and not is_mirror_up and String(PLATES[plate][0]) == id and (id == "clear" or _blur() < SHARP)


func has_moon() -> bool:
	return is_white() and is_mirror_up and _found > 1.1


# --- Working it


func _press(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra") and state != "cold":
		put_out()
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		if state == "cold":
			light_gas()
		elif state == "white":
			swing_mirror(not is_mirror_up)
	elif state == "white" and not is_mirror_up:
		if event.is_action_pressed(&"right"):
			next_plate(1)
		elif event.is_action_pressed(&"left"):
			next_plate(-1)


func light_gas() -> void:
	state = "gas"
	_heat = 0.15
	sound("hospital_theater_gas_up", LENS, -8.0)
	_roar.play()
	set_process(true)
	if _screen != null:
		_screen.lower(true)
	_show()


func put_out() -> void:
	if state == "cold":
		return
	state = "cold"
	_heat = 0.0
	_found = 0.0
	is_mirror_up = false
	sound("hospital_theater_out", LENS, -6.0)
	_roar.stop()
	_pose_mirror(true)
	_look()
	_show()
	if _house != null and _house.is_lit and _house.step != "end":
		_house.wake()


func next_plate(by: int) -> void:
	if _coming >= 0:
		return
	_coming = posmod(plate + by, PLATES.size())
	sound("hospital_theater_slide", Vector3(0, 1.35, -0.2), -7.0, randf_range(0.95, 1.05))
	if _screen != null:
		_screen.material.set_shader_parameter(&"next_plate", _picture(_coming))
		_screen.material.set_shader_parameter(&"next_clear", 1.0 if PLATES[_coming][0] == "clear" else 0.0)
	_tween = create_tween()
	_tween.tween_method(func(t: float) -> void:
		_slide = t * by
		_carrier.position.x = _slide * 0.26 * (1.0 if absf(_slide) < 0.5 else -1.0) if absf(_slide) < 1.0 else 0.0
		if _screen != null:
			_screen.material.set_shader_parameter(&"slide", _slide), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void: _put_in(_coming))


func swing_mirror(up: bool) -> void:
	is_mirror_up = up
	_found = 0.0
	sound("hospital_theater_mirror", MIRROR, -8.0, 1.0 if up else 0.9)
	_pose_mirror()
	_look()
	_show()


## Points the beam at a place on the ceiling, from under the middle of the glass.
func aim_at(place: Vector2) -> void:
	_aim = Vector2(clampf(place.x, -3.4, 3.4), clampf(place.y, -2.7, 3.2))
	_show_light()


## Lights it and shows a plate, or the moon in the ceiling. For pictures.
func show_off(which: int, to_the_moon: bool) -> void:
	light_gas()
	state = "white"
	_heat = 1.0
	focus = PLATES[which][2]
	_put_in(which)
	_house.turn_gas(HospitalTheater.LOW, true)
	if to_the_moon:
		swing_mirror(true)
		var way := _house.moon_from(to_global(MIRROR)) # In a straight line through the glass.
		var up := (HospitalTheater.CEILING + _house.global_position.y - to_global(MIRROR).y) / way.y
		var there := _house.to_local(to_global(MIRROR) + way * up)
		aim_at(Vector2(there.x, there.z))
		_house.light_up()
		_house.show_lit()
		_look(true)
	_show()


func _put_in(which: int) -> void:
	plate = which
	_coming = -1
	_slide = 0.0
	_carrier.position.x = 0.0
	if _screen != null:
		_screen.material.set_shader_parameter(&"slide", 0.0)
		_screen.material.set_shader_parameter(&"now_plate", _picture(which))
		_screen.material.set_shader_parameter(&"now_clear", 1.0 if PLATES[which][0] == "clear" else 0.0)
	_show_light()
	_hint()


func _picture(which: int) -> Texture2D:
	var id := String(PLATES[which][0])
	if id == "clear":
		return null
	if not _pictures.has(id):
		_pictures[id] = load(FOLDER + id + ".webp") as Texture2D
	return _pictures[id]


func _blur() -> float:
	return absf(focus - float(PLATES[plate][2]))


func _process(delta: float) -> void:
	var stick := _station.stick()
	match state:
		"gas": # Oxygen makes it white. Left alone, it falls back to yellow.
			_heat = clampf(_heat + delta * (0.38 if stick.y < -0.3 else -0.12), 0.15, 1.0)
			_roar.pitch_scale = 0.8 + 0.4 * _heat
			if _heat >= 1.0:
				state = "white"
				sound("hospital_theater_lime", LENS, -3.0)
				_hint()
				_show()
			_show_light()
		"white":
			if is_mirror_up:
				if stick != Vector2.ZERO:
					# On the ceiling, up in the picture is toward the audience.
					aim_at(_aim + Vector2(stick.x, -stick.y) * delta * 1.5)
				_follow_moon(delta)
			elif stick.y != 0.0:
				focus = clampf(focus - stick.y * delta * 0.5, -1.0, 1.0)
				_lens_tube.position.z = LENS.z + focus * 0.03
				_show_light()


func _follow_moon(delta: float) -> void:
	if _house == null or _house.is_lit:
		return
	var way := _way()
	var close := way.angle_to(_house.moon_from(to_global(MIRROR)))
	if close < 0.075:
		_found += delta
	else:
		_found = 0.0
	if _found > 1.1 and _house.step == "": # It works without a lecture too.
		_house.light_up()


## The way the beam goes, in the world.
func _way() -> Vector3:
	if not is_mirror_up:
		return -global_basis.z
	var over := Vector3(0, CEILING, 0)
	if _house != null:
		over = to_local(_house.to_global(Vector3(0, HospitalTheater.CEILING, 0)))
	return (to_global(over + Vector3(_aim.x, 0, _aim.y)) - to_global(MIRROR)).normalized()


# --- How it looks


func _look(at_once := false) -> void:
	var up := is_mirror_up
	var eye := to_global(EYE_UP if up else EYE)
	var to := to_global(LOOK_UP if up else LOOK)
	var goal := Transform3D(Basis.looking_at(to - eye, Vector3.UP), eye)
	if _view_tween != null:
		_view_tween.kill()
	if at_once or not _station.in_use():
		_station.aim(goal)
		_station.field_of_view = 88.0 if up else 62.0
		return
	var from := _station.view.global_transform
	_view_tween = create_tween().set_parallel()
	_view_tween.tween_method(func(t: float) -> void: _station.aim(from.interpolate_with(goal, t)), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	_view_tween.tween_property(_station, ^"field_of_view", 88.0 if up else 62.0, 1.1).set_trans(Tween.TRANS_SINE)


func _pose_mirror(instant := false) -> void:
	var to := deg_to_rad(-45.0) if is_mirror_up else deg_to_rad(-172.0)
	if instant:
		_mirror.rotation.x = to
	else:
		create_tween().tween_property(_mirror, ^"rotation:x", to, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _hint() -> void:
	match state:
		"cold":
			_station.say_hint("[E]  Open the gas and light it")
		"gas":
			_station.say_hint("Hold [W]  Add oxygen until the lime glows white      [Q]  Put it out")
		_:
			if is_mirror_up:
				_station.say_hint("[W] [A] [S] [D]  Point the light at the moon      [E]  Mirror down      [Q]  Put it out")
			else:
				_station.say_hint("%s      [A] [D]  Plates      [W] [S]  Focus      [E]  Mirror up      [Q]  Put it out" % PLATES[plate][1])


func _show() -> void:
	if not is_node_ready() and _station == null:
		return
	_hint()
	_pose_mirror(state == "cold")
	_show_light()


func _show_light() -> void:
	var on := state == "white"
	var bright := 1.0 if on else 0.0
	var dim := 0.0 if state == "cold" else _heat
	_lime.mesh.surface_set_material(0, Blocks.material("#fff4e0 r0.8 g3" if on else "#ffb050 r0.8 g1.2" if dim > 0.0 else "#d8d0c0 r0.9"))
	_ruby.mesh.surface_set_material(0, Blocks.material("#d8281a r0.1 g2.2" if on else "#a01c10 r0.1 g0.7" if dim > 0.0 else "#5a0c08 r0.1"))
	_halo.visible = dim > 0.0
	_halo_material.set_shader_parameter(&"level", dim)
	_station.prompt = "Work the magic lantern" if state == "cold" else "Go back to the lantern"
	if _screen != null:
		var power := (1.5 if on else 0.16 * dim * dim) * (0.0 if is_mirror_up else 1.0)
		_screen.material.set_shader_parameter(&"power", power)
		_screen.material.set_shader_parameter(&"warmth", 0.0 if on else 1.0)
		_screen.material.set_shader_parameter(&"blur", minf(_blur(), 1.0) if String(PLATES[plate][0]) != "clear" else 0.0)
	_glow.visible = on and not is_mirror_up
	_glow.light_energy = 1.1 if String(PLATES[plate][0]) == "clear" else 0.6
	_beam.visible = on
	_spot.visible = on and is_mirror_up
	if not on:
		if _house != null:
			_house.set_beam(global_position, Vector3.UP, 0.0)
		return
	var way := _way()
	var from := to_global(MIRROR if is_mirror_up else LENS + Vector3(0, 0, -0.04))
	var long := 3.0
	if is_mirror_up:
		long = 4.4 / maxf(way.y, 0.3) if _aim.length() < HospitalTheater.RADIUS else (CEILING - MIRROR.y) / maxf(way.y, 0.3)
	var across := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.UP).normalized()
	var wide := 1.35 if is_mirror_up else 2.5
	var cone := Basis(across * wide, way * long, across.cross(way).normalized() * wide)
	_beam.global_transform = Transform3D(cone, from + way * long * 0.5)
	_beam_material.set_shader_parameter(&"power", 0.55 if is_mirror_up else 0.42)
	_spot.global_transform = Transform3D(Basis.looking_at(way, Vector3.FORWARD if absf(way.y) > 0.9 else Vector3.UP), from)
	if _house != null:
		_house.set_beam(from, way, bright if is_mirror_up else 0.0)


func capture() -> Variant:
	return {"state": "white" if state == "white" else "cold", "plate": plate, "focus": focus, "mirror": is_mirror_up, "aim": [_aim.x, _aim.y]}


func restore(saved_state: Variant) -> void:
	var saved: Dictionary = saved_state if saved_state is Dictionary else {}
	focus = clampf(float(saved.get("focus", 0.0)), -1.0, 1.0)
	state = String(saved.get("state", "cold"))
	is_mirror_up = bool(saved.get("mirror", false)) and state == "white"
	var aim: Array = saved.get("aim", [2.6, -1.3])
	_aim = Vector2(float(aim[0]), float(aim[1]))
	_lens_tube.position.z = LENS.z + focus * 0.03
	if state == "white":
		_heat = 1.0
		_roar.play()
	_put_in(clampi(int(saved.get("plate", 0)), 0, PLATES.size() - 1))
	_pose_mirror(true)
	_show()
