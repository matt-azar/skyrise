class_name HospitalTheater
extends Prop
## The old operating theater as a whole: the painted glass, the gas and
## Dr. Hale's lecture. The origin is under the
## middle of the glass, at the height of the gallery's floor. The gas brackets, the
## lantern and the phonograph find it with `HospitalTheater.of(self)`.
##
## The lecture is "On Sleep". It goes from the gas to the lantern, plate by plate, and
## ends when the mirror finds the moon in the ceiling.

signal gas_changed
signal lecture_changed
signal lit_up(now: bool)

const GROUP := &"hospital_theater"
const VOICES := "hospital_theater/"
const CEILING := 3.5
const RADIUS := 2.75
const APEX := 5.36 # Where the moon's face seems to be.
## The plates the lecture needs, in the order they stand in the box.
const PLATES: Array[String] = ["eye", "poppy", "hedgehog", "owls", "moon", "clear"]
const LOW := 0.1 # The gas turned down.
## Where somebody might be standing, from the origin: the rows and the back wall.
const PLACES: Array[Vector3] = [
	Vector3(-4.2, 0.6, 1.0), Vector3(-4.9, 0.9, -0.6), Vector3(-3.0, 0.9, 3.0), Vector3(-1.5, 0.6, 3.1), Vector3(0.0, 0.9, 3.9), Vector3(1.7, 0.6, 3.2),
	Vector3(3.2, 0.9, 2.9), Vector3(4.3, 0.6, 0.9), Vector3(5.0, 0.9, -0.8), Vector3(-2.2, 1.2, 5.4), Vector3(2.4, 1.2, 5.2), Vector3(0.4, 1.2, 7.0),
]
const NOISES: Array[String] = ["cough_1", "cough_2", "rustle", "creak"]

## "" when there is no lecture, then "gas", "lime", "plates", "mirror" and "end".
var step := ""
var plate_due := 0
var gas := 1.0 # What it is turned to. The flames follow `flame`.
var flame := 1.0
var is_lit := false # The painted glass, by the lantern.
var given := 0 # How often the lecture reached its end.
var has_ended := false # He has said good night.
var phonograph: HospitalTheaterPhonograph
var lantern: HospitalTheaterLantern

var _glass: ShaderMaterial
var _pit: OmniLight3D
var _gallery: OmniLight3D
var _thrown: SpotLight3D
var _tween: Tween
var _bloom_tween: Tween
var _bloom := 0.0
var _beat: Timer
var _next_noise := 20.0
var _settled := 0.0


static func of(node: Node) -> HospitalTheater:
	return node.get_tree().get_first_node_in_group(GROUP) as HospitalTheater if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/hospital/theater_laylight.gdshader") as Shader
	_glass.set_shader_parameter(&"glass", load("res://art/textures/hospital_theater/laylight.webp"))
	_glass.set_shader_parameter(&"radius", RADIUS)
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * RADIUS * 2.0
	sheet.orientation = PlaneMesh.FACE_Y
	sheet.material = _glass
	var disc := part(sheet, Vector3(0, CEILING - 0.012, 0))
	disc.name = "Laylight"
	disc.rotation.z = PI # Faces down.
	_glass.set_shader_parameter(&"middle", disc.global_position)
	_pit = lamp(Vector3(0, 1.0, -1.1), Color("ffd3a0"), 2.4, 8.5)
	_gallery = lamp(Vector3(0, 2.75, 6.4), Color("ffd3a0"), 1.5, 8.0)
	_thrown = SpotLight3D.new()
	_thrown.position = Vector3(0, CEILING - 0.05, 0)
	_thrown.rotation.x = -PI / 2.0
	_thrown.spot_angle = 71.0
	_thrown.spot_range = 11.0
	_thrown.spot_attenuation = 0.35
	_thrown.spot_angle_attenuation = 0.25
	_thrown.light_specular = 0.1
	_thrown.light_bake_mode = Light3D.BAKE_DISABLED
	_thrown.light_projector = load("res://art/textures/hospital_theater/thrown.webp") as Texture2D
	_thrown.shadow_enabled = true # Pictures only show in lights with shadows, so ask for shadows of nothing.
	_thrown.shadow_caster_mask = 0
	_thrown.hide()
	add_child(_thrown)
	_beat = Timer.new()
	_beat.wait_time = 0.25
	_beat.timeout.connect(_think)
	add_child(_beat)
	_show_gas(gas)


# --- The gas


func turn_gas(to: float, instant := false) -> void:
	gas = to
	if _tween != null:
		_tween.kill()
	if instant:
		_show_gas(to)
	else:
		_tween = create_tween()
		_tween.tween_method(_show_gas, flame, to, 1.6).set_trans(Tween.TRANS_SINE)
	if to > 0.5 and is_lit:
		wake()


func _show_gas(now: float) -> void:
	flame = now
	_pit.light_energy = 2.4 * now
	_gallery.light_energy = 1.5 * now
	_gallery.visible = now > LOW + 0.02
	_glass.set_shader_parameter(&"gas", now)
	_glass.set_shader_parameter(&"evening", lerpf(0.42, 1.0, now)) # Eyes get used to the dark.
	gas_changed.emit()


# --- The lantern's light on the glass


## Points the lantern's mirror. Both are in the world. No power, no beam.
func set_beam(from: Vector3, way: Vector3, power: float) -> void:
	var middle: Vector3 = _glass.get_shader_parameter(&"middle")
	_glass.set_shader_parameter(&"beam_from", from - middle)
	_glass.set_shader_parameter(&"beam_way", way)
	_glass.set_shader_parameter(&"beam", power)


## The way from a point in the world to the moon's face in the glass.
func moon_from(from: Vector3) -> Vector3:
	return (to_global(Vector3(0, APEX, 0)) - from).normalized()


## The whole glass lights, and what is painted on it falls on the room.
func light_up() -> void:
	if is_lit:
		return
	is_lit = true
	sound("hospital_theater_bloom", Vector3(0, 3.2, 0), -3.0)
	turn_gas(0.0)
	_fade_bloom(1.0, 5.0)
	lit_up.emit(true)


## At once, for pictures.
func show_lit() -> void:
	_bloom_tween.kill()
	_show_bloom(1.0)
	turn_gas(0.0, true)


func wake() -> void:
	if not is_lit:
		return
	is_lit = false
	_fade_bloom(0.0, 1.6)
	if step == "end":
		_go("")
	lit_up.emit(false)


func _fade_bloom(to: float, seconds: float) -> void:
	if _bloom_tween != null:
		_bloom_tween.kill()
	_bloom_tween = create_tween()
	_bloom_tween.tween_method(_show_bloom, _bloom, to, seconds).set_trans(Tween.TRANS_SINE)


func _show_bloom(now: float) -> void:
	_bloom = now
	_glass.set_shader_parameter(&"bloom", now)
	_thrown.visible = now > 0.01
	_thrown.light_energy = now * 9.0


# --- The lecture


## Dr. Hale begins, from the phonograph.
func begin() -> void:
	wake()
	has_ended = false
	plate_due = 0
	_next_noise = randf_range(18.0, 30.0)
	_go("gas")
	_say("opening")


func stop_lecture() -> void:
	if step == "" or step == "end":
		return
	_go("")
	if phonograph != null:
		phonograph.voice.quiet()


func _go(to: String) -> void:
	step = to
	if to == "":
		_beat.stop()
	elif _beat.is_stopped():
		_beat.start()
	lecture_changed.emit()


func _say(line: String) -> void:
	if phonograph != null:
		phonograph.voice.speak(VOICES + line)


func is_speaking() -> bool:
	return phonograph != null and phonograph.voice.is_speaking()


func _think() -> void:
	if step != "end":
		_listen(_beat.wait_time)
	if is_speaking():
		_settled = 0.0
		return
	_settled += _beat.wait_time
	if _settled < 0.7: # He takes a breath.
		return
	match step:
		"gas":
			if gas < 0.5:
				_say("gas_down")
				_go("lime")
		"lime":
			if lantern != null and lantern.is_white():
				_say("lime_white")
				_go("plates")
		"plates":
			if lantern != null and lantern.shows_sharp(PLATES[plate_due]):
				_say("plate_" + PLATES[plate_due])
				plate_due += 1
				if plate_due == PLATES.size():
					_go("mirror")
		"mirror":
			if lantern != null and lantern.has_moon():
				_say("moon_found")
				light_up()
				_go("end")
				_after_the_end()


func _after_the_end() -> void:
	given += 1
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.memory["theater_given"] = given
		hospital.remark("Operated the lantern for the lecture On Sleep.")
	fact("hospital_lecture")
	while phonograph != null and phonograph.voice.is_speaking() and is_inside_tree():
		await get_tree().create_timer(0.3, false).timeout
	if step != "end" or not is_inside_tree():
		return
	await get_tree().create_timer(3.5, false).timeout
	if step == "end":
		_say("ending")
	has_ended = true


## Now and then a quiet cough or a creak comes from the rows, where nobody looks.
func _listen(seconds: float) -> void:
	_next_noise -= seconds
	if _next_noise <= 0.0:
		_next_noise = randf_range(24.0, 45.0)
		stir()


## Plays one of the noises from a place nobody sees. Returns the place, or INF.
func stir() -> Vector3:
	var hospital := Hospital.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var spots := PLACES.duplicate()
	spots.shuffle()
	for spot: Vector3 in spots:
		if player != null and player.global_position.distance_to(to_global(spot)) < 3.0:
			continue
		if hospital != null and hospital.is_watched(to_global(spot)):
			continue
		sound("hospital_theater_" + NOISES[randi() % NOISES.size()], spot, -20.0, randf_range(0.92, 1.08))
		return spot
	return Vector3.INF


func capture() -> Variant:
	return {"gas": gas, "lit": is_lit, "given": given, "ended": step == "end"}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	given = int(saved.get("given", 0))
	turn_gas(float(saved.get("gas", 1.0)), true)
	is_lit = bool(saved.get("lit", false)) and gas < 0.5
	_show_bloom(1.0 if is_lit else 0.0)
	if is_lit and bool(saved.get("ended", false)):
		_go("end")
	else:
		_go("")
