class_name HospitalWard
extends Prop
## The nurse's table in the middle of the ward, and what the ward's parts share: the
## night round, the call lights, the hospital radio and the star lantern.
##
## Miss Greer's round has one small thing to do at each bed. Whatever does it calls
## `did(bed)`. When all ten are done the lantern is lit and the ward sleeps.

signal round_began
## A bed was done, or the round began or ended.
signal round_changed
signal called(bed: int, on: bool)
signal radio_changed
## What the player carries now, by its id, or "".
signal carrying(id: String)
## Stars are on the ceiling, from 0 to 1.
signal starry(amount: float)

const GROUP := &"hospital_ward"
const DATA := "res://data/hospital/ward.json"
const ROOM := Rect2(-20, 3, 12, 12) ## On the floor's plan.
const DARK := 0.42 ## Of the usual exposure, under the stars.
const ANSWERED := 14.0 ## Seconds before somebody can have seen to a call light.
const TABLE := 0.76
const LANTERN := Vector3(-0.42, TABLE, -0.2)
const SHEET := Vector3(0.02, TABLE + 0.012, 0.14)
const TRAY := Vector3(0.56, TABLE, 0.02)

var on := false ## A round is under way.
var done: Array[int] = []
var rounds := 0
var calls: Dictionary[int, bool] = {}
var listening := 0 ## The bed whose headphones are on, or 0.
var stars := false
var beds: Dictionary[int, HospitalWardBed] = {}
var ivy: HospitalWardIvy

var _lamp_on := true
var _lamp: OmniLight3D
var _bulb: MeshInstance3D
var _lamp_handle: Interactable
var _lantern_handle: Interactable
var _tray_handle: Interactable
var _night_lamp: Node3D
var _thermometer: Node3D
var _thermometer_handle: Interactable
var _ticks: Array[Label3D] = []
var _music: AudioStreamPlayer
var _breath: AudioStreamPlayer3D
var _holding := ""
var _sky: MeshInstance3D
var _shine: ShaderMaterial
var _amount := 0.0
var _fade: Tween
var _world: WorldEnvironment
var _day: Environment
var _night: Environment

static var _data: Dictionary = {}


## The ward, or null, such as in a test of one prop.
static func of(node: Node) -> HospitalWard:
	return node.get_tree().get_first_node_in_group(GROUP) as HospitalWard if node.is_inside_tree() else null


## What the ward knows of a patient: the card, the pulse, what they say to a medicine.
static func about(patient: String) -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return (_data.patients as Dictionary).get(patient, {})


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_make_lamp()
	_make_lantern()
	_make_tray()
	_make_sheet()
	_music = AudioStreamPlayer.new()
	_music.volume_db = -14.0
	add_child(_music)
	Blocks.light_from_probes(self)
	_switch(true)
	_show_round()
	if OS.has_environment("WARD_SHOW"): # TEMPORARY
		FloorManager.when_complete(func() -> void: get_tree().create_timer(0.5).timeout.connect(_show_off))
	var poll := Timer.new()
	poll.wait_time = 0.2
	poll.autostart = true
	poll.timeout.connect(_look_around)
	add_child(poll)


func capture() -> Variant:
	return {"on": on, "done": done, "rounds": rounds, "lamp": _lamp_on, "stars": stars}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	on = bool(saved.get("on", false))
	done.clear()
	for bed: Variant in saved.get("done", []) as Array:
		done.append(int(bed))
	rounds = int(saved.get("rounds", 0))
	_switch(bool(saved.get("lamp", true)))
	_show_round()
	_shine_stars(bool(saved.get("stars", false)))


# The round

## Starts a round, or starts it over.
func begin(player: Player = null) -> void:
	on = true
	done.clear()
	_shine_stars(false)
	round_began.emit()
	_show_round()
	sound("page", SHEET, -10.0)
	if player != null and _holding != "ward_lamp":
		_take_lamp(player)
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.page("hospital_ward/round_begin")


## The small thing at this bed is done. It counts once in each round.
func did(bed: int) -> void:
	var line := String(about(Hospital.in_bed(bed)).get("done", ""))
	if not on or done.has(bed):
		Captions.say(self, line, 4.0)
		return
	done.append(bed)
	if beds.has(bed):
		beds[bed].sound("suburb_pencil", HospitalWardBed.CARD_AT, -10.0)
	Captions.say(self, line + ("\nBed %d. %d to go." % [bed, 10 - done.size()] if done.size() < 10 else "\nThat was the last one."), 4.6)
	_show_round()
	if done.size() >= 10:
		_finish()


func _finish() -> void:
	on = false
	rounds += 1
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.memory["ward_rounds"] = int(hospital.memory.get("ward_rounds", 0)) + 1
		hospital.remark("Did the night round. Ten beds, all settled.")
	fact("hospital_night_round")
	await get_tree().create_timer(3.0, false).timeout
	if not is_inside_tree() or on:
		return
	_show_round()
	_shine_stars(true)
	await get_tree().create_timer(5.0, false).timeout
	if hospital != null and is_inside_tree() and stars:
		hospital.page("hospital_ward/round_done")


func _show_round() -> void:
	for i: int in _ticks.size():
		_ticks[i].visible = done.has(i + 1)
	_show_tray()
	round_changed.emit()


func _show_tray() -> void:
	if on:
		_tray_handle.prompt = "Put back the night lamp" if _holding == "ward_lamp" else "Take the night lamp"
	else:
		_tray_handle.prompt = "Begin another round" if rounds > 0 else "Begin the night round"


# Call lights

func call_light(bed: int, now: bool) -> void:
	if calls.has(bed) == now:
		return
	if now:
		calls[bed] = true
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.tell(&"called", {"bed": bed})
			_answer(bed, hospital)
	else:
		calls.erase(bed)
	called.emit(bed, now)


## Somebody comes, as soon as nobody is looking.
func _answer(bed: int, hospital: Hospital) -> void:
	await get_tree().create_timer(ANSWERED, false).timeout
	if not is_inside_tree() or not calls.has(bed) or not beds.has(bed):
		return
	hospital.when_unseen(beds[bed], Vector3(0, 1.3, -0.8), func() -> void:
		if calls.has(bed):
			call_light(bed, false)
			hospital.tell(&"ward_answered", {"bed": bed}))


# The radio

func listen(bed: int) -> void:
	listening = bed
	if bed > 0:
		if _music.stream == null:
			_music.stream = Sounds.stream("loop_hospital_ward_radio")
		if not _music.playing:
			_music.play()
		Captions.say(self, "Hale Memorial, on the pillow. Something slow, for people who are awake.", 4.0)
	else:
		_music.stop()
	radio_changed.emit()


func ivy_sleeps() -> bool:
	return ivy != null and ivy.is_asleep()


func _show_off() -> void: # TEMPORARY
	begin()
	for bed: int in [1, 3, 6]:
		done.append(bed)
	_show_round()
	beds[5].raise(2)
	beds[2].raise(3)
	beds[1].dress(true)
	call_light(8, true)
	(get_parent().get_node("WardCurtain10")).call("draw", true)
	(get_parent().get_node("WardCupboard")).call("_swing", true)
	(get_parent().get_node("WardLightBox")).call("_hang", "quill")
	(get_parent().get_node("WardLightBox")).call("_light", true)
	(get_parent().get_node("WardBlindS2")).set("pulled", 1)
	(get_parent().get_node("WardBlindS2")).call("_pose", 0.55)
	(get_parent().get_node("WardStand1/")).call("_stand_medicine", "charcoal")
	(get_parent().get_node("WardStand3/")).call("_arrange", (get_parent().get_node("WardStand3/")).call("_own_flowers"))
	(get_parent().get_node("WardStand9/")).call("_leave_mint")
	if OS.has_environment("WARD_STARS"):
		on = false
		_shine_stars(true)


## Five times a second: what is carried, and whether the player is still near.
func _look_around() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var inside := _is_inside(player.global_position)
	var held := Hands.of(player).item if inside else null
	var now := String(held.id) if held != null else ""
	if now != _holding:
		_holding = now
		_night_lamp.visible = now != "ward_lamp"
		_thermometer.visible = now != "ward_thermometer"
		_thermometer_handle.prompt = "Put back the thermometer" if now == "ward_thermometer" else "Take the thermometer"
		_show_tray()
		carrying.emit(now)
	if listening > 0 and player.global_position.distance_to(beds[listening].global_position) > 2.7:
		listen(0)
	if stars or _night != null:
		_darken(stars and inside)


func _is_inside(at: Vector3) -> bool:
	var here := (get_parent() as Node3D).to_local(at)
	return ROOM.has_point(Vector2(here.x, here.z)) and here.y > -1.0 and here.y < 3.5


# What stands on the table

func _make_lamp() -> void:
	_bulb = part(HotelParts.shared("hospital_ward_bulb", func() -> Array: return [HotelParts.cylinder(0.2, 0.012, 0, 0, 0, "#ffe2b0 r0.4 g2.2")]), Vector3(-0.68, TABLE + 0.29, -0.22))
	_lamp = lamp(Vector3(-0.66, TABLE + 0.24, -0.18), Color("ffcf90"), 0.9, 3.6)
	_lamp_handle = handle("", Vector3(0.3, 0.44, 0.28), Vector3(-0.7, TABLE + 0.23, -0.22), func(_player: Player) -> void:
		sound("lamp_strike" if not _lamp_on else "click", Vector3(-0.7, 1.0, -0.2), -16.0, 1.2)
		_switch(not _lamp_on))


func _switch(now: bool) -> void:
	_lamp_on = now
	_lamp.visible = now
	_bulb.visible = now
	_lamp_handle.prompt = "Turn off the lamp" if now else "Turn on the lamp"


func _make_lantern() -> void:
	# A tin with holes punched in it, by Nurse Bell.
	part(HotelParts.shared("hospital_ward_lantern", func() -> Array:
		var made: Array = [HotelParts.cylinder(0.15, 0.02, 0, 0, 0, "#7a5a34 r0.6"), HotelParts.cylinder(0.13, 0.17, 0, 0.02, 0, "#b9bcbc r0.35 m0.8"),
			HotelParts.lathe([Vector2(0.068, 0), Vector2(0.05, 0.03), Vector2(0.012, 0.045), Vector2(0, 0.045)] as Array[Vector2], 0, 0.19, 0, "#17307f r0.3"),
			HotelParts.tube([Vector3(-0.066, 0.17, 0), Vector3(-0.05, 0.25, 0), Vector3(0, 0.28, 0), Vector3(0.05, 0.25, 0), Vector3(0.066, 0.17, 0)] as Array[Vector3], 0.003, "#b9bcbc r0.35 m0.8")]
		for i: int in 26:
			var turn := i * 2.4
			made.append(HotelParts.turned(HotelParts.box(0.009, 0.009, 0.003, sin(turn) * 0.0655, 0.035 + fmod(i * 0.061, 0.135), cos(turn) * 0.0655, "#ffe2a8 r0.4 g1.6"), Vector3(0, rad_to_deg(turn), 45)))
		return made), LANTERN)
	_lantern_handle = handle("Light the star lantern", Vector3(0.18, 0.3, 0.18), LANTERN + Vector3(0, 0.14, 0), func(_player: Player) -> void:
		sound("pier_moon_lamp", LANTERN, -12.0)
		_shine_stars(not stars))


func _shine_stars(now: bool) -> void:
	stars = now
	_lantern_handle.prompt = "Put out the star lantern" if now else "Light the star lantern"
	if _sky == null:
		if not now:
			return
		_make_sky()
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	if now:
		_sky.show()
		_breath.play()
		sound("hospital_ward_lullaby", LANTERN + Vector3(0, 0.2, 0), -7.0)
	_fade.tween_method(_show_sky, _amount, 1.0 if now else 0.0, 5.0 if now else 1.6).set_trans(Tween.TRANS_SINE)
	if not now:
		_fade.tween_callback(func() -> void:
			_sky.hide()
			_breath.stop())


func _make_sky() -> void:
	_shine = ShaderMaterial.new()
	_shine.shader = load("res://game/props/hospital/ward_stars.gdshader") as Shader
	var inside := BoxMesh.new()
	inside.size = Vector3(11.6, 3.4, 11.6)
	inside.material = _shine
	_sky = MeshInstance3D.new()
	_sky.mesh = inside
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sky)
	# The room's middle, whichever way the table stands.
	var floor_root := get_parent() as Node3D
	_sky.global_transform = floor_root.global_transform * Transform3D(Basis.IDENTITY, Vector3(-13.975, 1.76, 8.975))
	_shine.set_shader_parameter(&"lantern", to_global(LANTERN + Vector3(0, 0.12, 0)))
	_breath = loop("loop_hospital_ward_breath", Vector3(0, 1.0, 0), -13.0, 16.0)


func _show_sky(amount: float) -> void:
	_amount = amount
	_shine.set_shader_parameter(&"amount", amount)
	starry.emit(amount)
	if _night != null:
		_night.tonemap_exposure = _day.tonemap_exposure * lerpf(1.0, DARK, amount)
		_night.ambient_light_energy = _day.ambient_light_energy * lerpf(1.0, 0.7, amount)


## Baked light cannot be turned down, so the picture is, from a copy of its settings.
func _darken(now: bool) -> void:
	if now and _night == null:
		for node: Node in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			_world = node as WorldEnvironment
			if _world.environment != null:
				_day = _world.environment
				_night = _day.duplicate() as Environment
				_world.environment = _night
				_show_sky(_amount)
				return
	elif not now and _night != null and (_amount <= 0.01 or stars):
		_put_back()


func _put_back() -> void:
	if _night != null and is_instance_valid(_world) and _world.environment == _night:
		_world.environment = _day
	_night = null


func _exit_tree() -> void:
	_put_back()


func _make_tray() -> void:
	_night_lamp = pivot(TRAY + Vector3(-0.1, 0.018, 0))
	part(lamp_mesh(), Vector3.ZERO, _night_lamp)
	_tray_handle = handle("", Vector3(0.2, 0.3, 0.3), TRAY + Vector3(-0.1, 0.15, 0), func(player: Player) -> void:
		if not on:
			begin(player)
		elif _holding == "ward_lamp":
			Hands.of(player).discard()
		else:
			_take_lamp(player))
	_thermometer = pivot(TRAY + Vector3(0.1, 0.024, 0.04))
	part(thermometer_mesh(), Vector3.ZERO, _thermometer)
	_thermometer_handle = handle("Take the thermometer", Vector3(0.16, 0.1, 0.24), TRAY + Vector3(0.1, 0.05, 0.03), func(player: Player) -> void:
		sound("hotel_glass", TRAY, -24.0, 1.5)
		if _holding == "ward_thermometer":
			Hands.of(player).discard()
			return
		var held := Held.new(&"ward_thermometer", "Thermometer", Vector3(0.03, 0.02, 0.16))
		var mesh := MeshInstance3D.new()
		mesh.mesh = thermometer_mesh()
		held.add_child(mesh)
		held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.5, 0.2)), Vector3(0.14, -0.15, -0.34))
		Hands.of(player).take(held)
		Captions.say(self, "Shaken down. It goes to a pillow.", 2.6))


func _take_lamp(player: Player) -> void:
	sound("hotel_glass", TRAY, -20.0, 0.8)
	var held := Held.new(&"ward_lamp", "Night lamp", Vector3(0.12, 0.2, 0.12))
	var mesh := MeshInstance3D.new()
	mesh.mesh = lamp_mesh()
	held.add_child(mesh)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.14, -0.05)
	light.light_color = Color("ffc070")
	light.light_energy = 0.55
	light.omni_range = 3.2
	light.light_specular = 0.1
	held.add_child(light)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.24, -0.36, -0.52))
	Hands.of(player).take(held)


static func lamp_mesh() -> ArrayMesh:
	return HotelParts.shared("hospital_ward_night_lamp", func() -> Array:
		return [HotelParts.lathe([Vector2(0.05, 0), Vector2(0.052, 0.01), Vector2(0.044, 0.03), Vector2(0.04, 0.05), Vector2(0.028, 0.062), Vector2(0, 0.062)] as Array[Vector2], 0, 0, 0, "#17307f r0.22"),
				HotelParts.lathe([Vector2(0.024, 0), Vector2(0.034, 0.03), Vector2(0.03, 0.07), Vector2(0.018, 0.1), Vector2(0, 0.1)] as Array[Vector2], 0, 0.062, 0, "#ffe0a6 r0.3 g2"),
				HotelParts.lathe([Vector2(0.07, 0), Vector2(0.066, 0.02), Vector2(0.03, 0.055), Vector2(0.014, 0.06), Vector2(0, 0.06)] as Array[Vector2], 0, 0.145, 0, "#ece9de r0.22"),
				HotelParts.tube([Vector3(0.045, 0.035, 0), Vector3(0.085, 0.05, 0), Vector3(0.088, 0.1, 0), Vector3(0.06, 0.16, 0)] as Array[Vector3], 0.004, "#b9bcbc r0.28 m0.85")])


static func thermometer_mesh() -> ArrayMesh:
	return HotelParts.shared("hospital_ward_thermometer", func() -> Array:
		return [HotelParts.turned(HotelParts.cylinder(0.008, 0.13, 0, -0.065, 0, "#e6efee r0.05"), Vector3(90, 0, 0)), HotelParts.turned(HotelParts.cylinder(0.0085, 0.012, 0, -0.006, -0.066, "#b9bcbc r0.1 m0.9"), Vector3(90, 0, 0)),
				HotelParts.box(0.0015, 0.001, 0.08, 0, 0.0036, 0, "#23211f r0.5"), HotelParts.turned(HotelParts.cylinder(0.0088, 0.01, 0, -0.005, 0.064, "#17307f r0.3"), Vector3(90, 0, 0))])


func _make_sheet() -> void:
	var titles := PackedStringArray()
	var names := PackedStringArray()
	for bed: int in range(1, 11):
		var patient := Hospital.in_bed(bed)
		var name_of := String(Hospital.patient(patient).get("name", ""))
		names.append("%d  %s" % [bed, name_of.get_slice(" ", name_of.get_slice_count(" ") - 1).capitalize()])
		titles.append(String(about(patient).get("short", "")))
	var paper := pivot(SHEET)
	paper.rotation = Vector3(0, 0.05, 0)
	var ink := Color("26241f")
	_flat("NIGHT ROUND", 0.017, Vector3(0, 0, -0.135), "typed", ink, paper)
	var left := _flat("\n".join(names), 0.0125, Vector3(-0.098, 0, 0.012), "typed", ink, paper)
	var right := _flat("\n".join(titles), 0.0185, Vector3(-0.012, 0, 0.012), "hand", Color("25356b"), paper)
	for i: int in 10:
		_ticks.append(_flat("✓", 0.018, Vector3(0.106, 0, 0.012 + (i - 4.5) * ROW), "", Color("b0302a"), paper))
	for label: Label3D in [left, right]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Fonts differ in height, so each column gets the same steps.
	_even(left, "typed")
	_even(right, "hand")
	var station := station("Read the round sheet", "[Esc]  Step away", Vector3(0.26, 0.06, 0.34), SHEET, SHEET + Vector3(0, 0.36, 0.08), SHEET)
	station.field_of_view = 52.0


const ROW := 0.0222 ## Meters from one line of the sheet to the next.


func _even(label: Label3D, font: String) -> void:
	var tall := (Lettering.font(font) if not font.is_empty() else ThemeDB.fallback_font).get_height(64)
	label.line_spacing = ROW / label.pixel_size - tall


func _flat(text: String, height: float, at: Vector3, font: String, color: Color, parent: Node3D) -> Label3D:
	var label := words(text, height, at + Vector3(0, 0.0015, 0), color, font, parent)
	label.rotation.x = -PI / 2.0
	label.visibility_range_end = 5.0
	return label
