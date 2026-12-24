class_name HospitalTheater
extends Prop
## The old operating theater as a whole: the painted glass, the gas, Dr. Hale's
## lecture and the audience, which is heard and never seen. The origin is under the
## middle of the glass, at the height of the gallery's floor. The gas brackets, the
## lantern and the phonograph find it with `HospitalTheater.of(self)`.
##
## The lecture is "On Sleep". It goes from the gas to the lantern, plate by plate, and
## ends when the mirror finds the moon in the ceiling. By then everybody is asleep.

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
const RESTLESS: Array[String] = ["cough_1", "cough_2", "rustle", "scrape", "shh", "creak"]
const DROWSY: Array[String] = ["yawn_1", "yawn_2", "creak", "rustle", "cough_2"]
const ASLEEP: Array[String] = ["snore", "creak"]

## "" when there is no lecture, then "gas", "lime", "plates", "mirror" and "asleep".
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
var _breath: AudioStreamPlayer3D
var _tween: Tween
var _bloom_tween: Tween
var _bloom := 0.0
var _beat: Timer
var _next_noise := 6.0
var _settled := 0.0
var _cards: Node3D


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
	_pit = lamp(Vector3(0, 1.0, -1.1), Color("ffc27a"), 2.4, 8.5)
	_gallery = lamp(Vector3(0, 2.75, 6.4), Color("ffc27a"), 1.5, 8.0)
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
	_breath = loop("loop_hospital_theater_breath", Vector3(0, 0.8, 3.5), -60.0, 20.0)
	_breath.unit_size = 6.0
	_cards = pivot(Vector3.ZERO)
	_make_cards()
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


func wake() -> void:
	if not is_lit:
		return
	is_lit = false
	_fade_bloom(0.0, 1.6)
	if step == "asleep":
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
	_thrown.light_energy = now * 5.0


# --- The lecture


## Dr. Hale begins, from the phonograph.
func begin() -> void:
	wake()
	has_ended = false
	plate_due = 0
	_next_noise = 4.0
	sound("hospital_theater_settle", Vector3(0, 0.6, 4.5), -9.0)
	_go("gas")
	_say("opening")


func stop_lecture() -> void:
	if step == "" or step == "asleep":
		return
	_go("")
	if phonograph != null:
		phonograph.voice.quiet()


func _go(to: String) -> void:
	step = to
	if to == "":
		_beat.stop()
		_breath.stop()
	elif _beat.is_stopped():
		_beat.start()
	lecture_changed.emit()


func _say(line: String) -> void:
	if phonograph != null:
		phonograph.voice.speak(VOICES + line)


func is_speaking() -> bool:
	return phonograph != null and phonograph.voice.is_speaking()


## What the lecture waits for, in a few words, or "".
func wants() -> String:
	match step:
		"gas":
			return "He waits for the gas to be turned down."
		"lime":
			return "He waits for the lantern."
		"plates":
			return "He waits for the clear glass." if PLATES[plate_due] == "clear" else "He waits for the plate of the %s." % PLATES[plate_due]
		"mirror":
			return "He waits for the mirror to find the moon."
	return ""


func _think() -> void:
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
				_go("asleep")
				_after_the_end()


func _after_the_end() -> void:
	given += 1
	_breath.play()
	create_tween().tween_property(_breath, ^"volume_db", -4.0, 7.0).from(-34.0)
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.memory["theater_given"] = given
		hospital.remark("Put a full house to sleep with a lecture.")
	fact("hospital_lecture")
	while phonograph != null and phonograph.voice.is_speaking() and is_inside_tree():
		await get_tree().create_timer(0.3, false).timeout
	if step != "asleep" or not is_inside_tree():
		return
	await get_tree().create_timer(3.5, false).timeout
	if step == "asleep":
		_say("ending")
	has_ended = true
	if hospital != null:
		for card: Node3D in _cards.get_children():
			hospital.when_unseen(self, card.position, card.show)


## How far gone the audience is, from 0 to 1.
func drowsiness() -> float:
	match step:
		"plates":
			return 0.25 + 0.6 * plate_due / PLATES.size()
		"mirror", "asleep":
			return 1.0
	return 0.0


## Somebody coughs, or yawns, wherever the player is not looking.
func _listen(seconds: float) -> void:
	_next_noise -= seconds
	if _next_noise > 0.0:
		return
	var tired := drowsiness()
	_next_noise = randf_range(5.0, 11.0) + 7.0 * tired
	answer(ASLEEP if tired > 0.9 else DROWSY if tired > 0.45 else RESTLESS)


## Plays one of these from a place nobody sees. Returns the place, or INF.
func answer(noises: Array[String]) -> Vector3:
	var hospital := Hospital.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var spots := PLACES.duplicate()
	spots.shuffle()
	for spot: Vector3 in spots:
		if player != null and player.global_position.distance_to(to_global(spot)) < 2.2:
			continue
		if hospital != null and hospital.is_watched(to_global(spot)):
			continue
		sound("hospital_theater_" + noises[randi() % noises.size()], spot, -9.0, randf_range(0.92, 1.08))
		return spot
	return Vector3.INF


## Everybody finds a place. The bell does this.
func settle() -> void:
	sound("hospital_theater_settle", Vector3(0, 0.6, 4.5), -7.0)


## The programs people left on the rails. Nobody saw them put there.
func _make_cards() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	for place: Array in [[-24.0, 1, 0.3], [18.0, 1, -0.2], [-8.0, 2, 0.15], [29.0, 2, 0.5], [-31.0, 3, -0.4], [12.0, 3, 0.1], [66.0, 2, 0.3], [-70.0, 1, -0.1]]:
		var row: int = place[1]
		var way := deg_to_rad(place[0])
		var far := 2.7 + 0.75 * (row - 1) + 0.01
		var card := pivot(Vector3(signf(sin(way)) * 0.7 + far * sin(way), -1.35 + 0.3375 * row + 1.021, -1.42 + far * cos(way)), _cards)
		card.rotation.y = way + float(place[2])
		var paper := box(Vector3(0.12, 0.002, 0.17), Vector3.ZERO, "#e6dcc0 r0.95", card)
		paper.visibility_range_end = 12.0
		var title := words("ON SLEEP", 0.017, Vector3(0, 0.002, -0.05), Color("3a2a20"), "serif_bold", card)
		title.rotation.x = -PI / 2.0
		title.visibility_range_end = 4.0
		var small := words("a lecture\nwith lantern views", 0.009, Vector3(0, 0.002, -0.015), Color("3a2a20"), "serif_italic", card)
		small.rotation.x = -PI / 2.0
		small.visibility_range_end = 4.0
		card.hide()


func capture() -> Variant:
	return {"gas": gas, "lit": is_lit, "given": given, "asleep": step == "asleep"}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	given = int(saved.get("given", 0))
	turn_gas(float(saved.get("gas", 1.0)), true)
	for card: Node3D in _cards.get_children():
		card.visible = given > 0
	is_lit = bool(saved.get("lit", false)) and gas < 0.5
	_show_bloom(1.0 if is_lit else 0.0)
	if is_lit and bool(saved.get("asleep", false)):
		_go("asleep")
		_breath.volume_db = -4.0
		_breath.play()
	else:
		_go("")
