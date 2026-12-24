class_name HauntedBoiler
extends HauntedProp
## The furnace under the house. Feed it coal with the draft open and it wakes:
## its eyes open, the gas in the cellar burns brighter, and it has opinions.
##
## Its wheels send steam and knocking up the pipes, told to the house as
## "knock" {"at"}. "heat" {"level"} tells it how warm things are, from 0 to 1.

const MOUTH := Vector3(0, 0.62, 1.0)
const DOOR := Vector2(0.74, 0.6)
const EYES := Vector3(0.45, 1.72, 0.7)
const GAUGE := Vector3(0, 1.6, 1.09)
const ASH := Vector3(0, 0.25, 0.96)
const PIPES := Vector3(-1.62, 0, 0.55)
const DRAFT := Vector3(1.42, 1.15, 0.5)
const SHELF := Vector3(2.6, 1.32, -1.24)
const FULL := 6.0
const BURN := 75.0 # Seconds for one shovelful.
const AWAKE := 0.45
const LINES: Array[String] = ["ship", "winters", "earth", "knock", "ash", "shaft", "watchman"]
const FINDS: Array[String] = ["a wedding ring", "a china hand", "a door key marked 13", "a glass eye", "a set of false teeth", "a love letter, not even warm"]

var coal := 1.0
var heat := 0.15
var is_open := false
var draft_open := false
var raked := 0

var _voice: Voice
var _said := 0
var _has_woken := false
var _door: Node3D
var _door_handle: Interactable
var _fire: Node3D
var _flames: Array[HauntedFlame] = []
var _embers: StandardMaterial3D
var _eye_glow: StandardMaterial3D
var _lids: Array[Node3D] = []
var _needle: Node3D
var _lever: Node3D
var _glow: OmniLight3D
var _roar: AudioStreamPlayer3D
var _finds: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _brackets: Array[HauntedBracket] = []
var _band := -1
var _next_flap := 0.0


func _ready() -> void:
	remember()
	_embers = _glowing(Color(1.0, 0.3, 0.06))
	_eye_glow = _glowing(Color(1.0, 0.5, 0.12))
	_make_mouth()
	_make_eyes()
	_make_gauge()
	_make_pipes()
	_make_ash_door()
	_voice = Voice.add_to(self, MOUTH + Vector3(0, 0.6, 0.2), 1.0)
	_roar = loop("loop_haunted_under_fire", MOUTH, -10.0, 12.0)
	_glow = lamp(MOUTH + Vector3(0, 0.25, 0.75), Color(1.0, 0.45, 0.15), 0.0, 6.0)
	handle("Talk to the furnace", Vector3(1.3, 0.5, 0.3), Vector3(0, 1.98, 0.85), func(_by: Player) -> void: talk())
	_swing(is_open, true)
	_set_draft(draft_open, true)
	_show_finds()
	_burn(0.0)


func capture() -> Variant:
	return {"coal": coal, "raked": raked, "draft": draft_open, "woken": _has_woken}


func restore(state: Variant) -> void:
	coal = state.coal
	raked = int(state.raked)
	_has_woken = state.woken
	_set_draft(state.draft, true)
	heat = _wanted()
	_show_finds()
	_burn(0.0)


## Puts coal on the fire.
func stoke(shovelfuls := 1.0) -> void:
	coal = minf(coal + shovelfuls, FULL)
	sound("haunted_under_throw", MOUTH, -3.0)
	if coal >= FULL:
		say("full")


## Says the next thing on its mind, if it is awake.
func talk() -> void:
	if _voice.is_speaking():
		return
	var house := HauntedHouse.of(self)
	if heat < AWAKE:
		Captions.say(self, "It snores, faintly. The coal is next door." if draft_open else "It snores, faintly. The draft is shut, and it is nearly out of coal.")
	elif house != null and house.is_at_peace() and _said % 3 == 0:
		_said += 1
		say("peace")
	else:
		say(LINES[_said % LINES.size()])
		_said += 1


func say(what: String) -> void:
	_voice.speak("haunted_under/boiler_" + what)


func _process(delta: float) -> void:
	coal = maxf(coal - delta / BURN * (1.0 if draft_open else 0.4), 0.6)
	heat = move_toward(heat, _wanted(), delta * 0.09)
	var house := HauntedHouse.of(self)
	if house != null and house.distance(global_position) > 16.0:
		if _roar.playing:
			_roar.stop()
		return
	_burn(delta)
	_tell_the_house(house)
	if heat >= AWAKE and not _has_woken:
		_has_woken = true
		say("wake")
		fact("haunted_boiler")
	_point()


func _wanted() -> float:
	return clampf(coal / 4.6, 0.0, 1.0) * (1.0 if draft_open else 0.4)


func _burn(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var breath := 0.85 + 0.15 * sin(t * 1.55)
	_embers.emission_energy_multiplier = (0.35 + heat * 3.2) * breath
	_eye_glow.emission_energy_multiplier = (0.1 + heat * 2.6) * breath
	_glow.light_energy = (0.25 + heat * 1.5) * breath * (1.0 if is_open else 0.55)
	for i: int in _flames.size():
		_flames[i].lit = is_open and heat > 0.12 + i * 0.13
		_flames[i].scale = Vector3.ONE * (0.6 + heat * 0.9 + 0.1 * sin(t * 5.0 + i * 2.0))
	for lid: Node3D in _lids:
		lid.scale.y = clampf(1.0 - heat * 1.5, 0.12, 0.88) if absf(sin(t * 0.37)) > 0.03 else 0.95
	_needle.rotation.z = lerpf(2.1, -2.1, clampf(heat + 0.015 * sin(t * 7.0), 0.0, 1.0))
	if is_inside_tree() and not _roar.playing:
		_roar.play()
	_roar.volume_db = lerpf(-22.0, -4.0, heat)
	if _voice.is_speaking() and not is_open and t > _next_flap: # Its jaw moves.
		_next_flap = t + randf_range(0.12, 0.3)
		var flap := create_tween()
		flap.tween_property(_door, ^"rotation:y", -randf_range(0.1, 0.32), 0.08)
		flap.tween_property(_door, ^"rotation:y", 0.0, 0.12)


## The gas burns higher as the cellar warms.
func _tell_the_house(house: HauntedHouse) -> void:
	var band := roundi(heat * 4.0)
	if band == _band:
		return
	_band = band
	if _brackets.is_empty():
		for node: Node in get_parent().get_children():
			if node is HauntedBracket and (node as Node3D).global_position.distance_to(global_position) < 15.0:
				_brackets.append(node as HauntedBracket)
	for one: HauntedBracket in _brackets:
		if one.flame != null:
			one.flame.create_tween().tween_property(one.flame, ^"scale", Vector3.ONE * (0.8 + heat * 0.9), 1.5)
	if house != null:
		house.tell(&"heat", {"level": heat})


func _point() -> void:
	var held := Hands.carried(self)
	if not is_open:
		_door_handle.prompt = "Open the fire door"
	elif held is HauntedShovel and held.data.load == "coal":
		_door_handle.prompt = "Stoke the fire"
	elif held is HauntedScuttle and (held as HauntedScuttle).is_full:
		_door_handle.prompt = "Tip in the coal"
	else:
		_door_handle.prompt = "Shut the fire door"


func _on_mouth_used(_player: Player) -> void:
	var held := Hands.carried(self)
	if is_open and held is HauntedShovel and held.data.load == "coal":
		(held as HauntedShovel).fill("")
		stoke()
	elif is_open and held is HauntedScuttle and (held as HauntedScuttle).is_full:
		(held as HauntedScuttle).fill(false)
		stoke(2.0)
	else:
		_swing(not is_open)


func _swing(now: bool, at_once := false) -> void:
	is_open = now
	var turn := -1.75 if now else 0.0
	if at_once:
		_door.rotation.y = turn
		return
	sound("haunted_under_firedoor", MOUTH, -5.0, 1.0 if now else 0.9)
	create_tween().tween_property(_door, ^"rotation:y", turn, 0.6).set_trans(Tween.TRANS_SINE)


func _set_draft(now: bool, at_once := false) -> void:
	draft_open = now
	var turn := -0.75 if now else 0.75
	if at_once:
		_lever.rotation.z = turn
		return
	sound("haunted_under_firedoor", DRAFT, -10.0, 1.6)
	create_tween().tween_property(_lever, ^"rotation:z", turn, 0.4).set_trans(Tween.TRANS_SINE)
	if now:
		sound("haunted_gas_on", MOUTH, -6.0, 0.5)


## Steam goes up a pipe, and the knocking with it, floor by floor.
func _open_valve(i: int) -> void:
	sound("haunted_under_valve", PIPES + Vector3(0, 1.0, 0), -8.0)
	_wheels[i].create_tween().tween_property(_wheels[i], ^"rotation:z", _wheels[i].rotation.z - TAU * 0.75, 0.8).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.8).timeout
	if heat < 0.3:
		Captions.say(self, "A sigh, and a little rust. There is no steam to send.")
		return
	sound("haunted_under_steam", PIPES + Vector3(0, 1.6, 0), -8.0)
	heat = maxf(heat - 0.12, 0.0)
	var house := HauntedHouse.of(self)
	var to: Vector3 = [Vector3(0, 9.4, 11.0), Vector3(0, 5.4, -10.0), Vector3(-6, 1.4, 11.0)][i]
	for step: int in 5:
		await get_tree().create_timer(0.55 - step * 0.04).timeout
		sound("haunted_under_pipe_knock", PIPES + Vector3(0, 2.4 + step * (1.6 if i < 2 else 0.1), 0), -4.0 - step * 3.0, 1.0 + step * 0.05)
	if house != null:
		house.tell(&"knock", {"at": (house.get_parent() as Node3D).to_global(to)})
		await get_tree().create_timer(1.7).timeout
		sound("haunted_under_pipe_knock", PIPES + Vector3(0, 2.6, 0), -16.0, 1.25) # Somebody knocks back.
		await get_tree().create_timer(0.3).timeout
		sound("haunted_under_pipe_knock", PIPES + Vector3(0, 2.6, 0), -16.0, 1.25)


func _rake(_player: Player) -> void:
	sound("haunted_under_rake", ASH, -5.0)
	if raked >= FINDS.size():
		Captions.say(self, "Ash. Clean, gray, and slightly smug.")
		return
	raked += 1
	_show_finds()
	Captions.say(self, "It would not burn: %s. You set it on the shelf." % FINDS[raked - 1])


func _show_finds() -> void:
	for i: int in _finds.size():
		_finds[i].visible = i < raked


func _make_mouth() -> void:
	_fire = pivot(MOUTH)
	part(_plate(DOOR), Vector3(0, DOOR.y / 2.0, -0.045), _fire).material_override = _embers
	for i: int in 9:
		var lump := ball(0.055 + 0.02 * absf(sin(i * 4.1)), Vector3((i - 4) * 0.075, 0.045 + 0.03 * absf(cos(i * 2.3)), 0.0), "#141010 r1", _fire)
		lump.scale = Vector3(1, 0.8, 0.5)
	for i: int in 6:
		_flames.append(HauntedFlame.add_to(_fire, Vector3((i - 2.5) * 0.1, 0.06, 0.02), 7.0))
	_door = pivot(MOUTH + Vector3(-DOOR.x / 2.0, 0, 0.075))
	var iron := "haunted_under_castiron"
	for y: float in [0.03, 0.17, 0.43, 0.57]: # Bars that could be teeth.
		rounded(Vector3(DOOR.x, 0.06, 0.05), 0.012, Vector3(DOOR.x / 2.0, y, 0), iron, _door)
	for i: int in 8:
		for row: float in [0.245, 0.355]:
			var tooth := lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.032, 0.05), Vector2(0.012, 0.105), Vector2(0, 0.11)], Vector3(0.05 + i * (DOOR.x - 0.1) / 7.0, 0.19 if row < 0.3 else 0.41, 0.0), iron, _door)
			if row > 0.3:
				tooth.rotation.x = PI
	for y: float in [0.1, 0.5]:
		box(Vector3(DOOR.x, 0.09, 0.03), Vector3(DOOR.x / 2.0, y, -0.005), iron, _door)
	cylinder(0.02, 0.16, Vector3(DOOR.x - 0.07, 0.3, 0.07), "haunted_brass", _door)
	_door_handle = handle("", Vector3(DOOR.x + 0.1, DOOR.y + 0.04, 0.2), MOUTH + Vector3(0, DOOR.y / 2.0, 0.1), _on_mouth_used)


func _make_eyes() -> void:
	for side: float in [-1.0, 1.0]:
		var eye := pivot(EYES * Vector3(side, 1, 1))
		eye.rotation.y = side * 0.32
		var glass := cylinder(0.15, 0.03, Vector3.ZERO, "#ffffff", eye)
		glass.rotation.x = PI / 2.0
		glass.material_override = _eye_glow
		tube(_ring(0.16, 24), 0.024, "haunted_brass", eye)
		box(Vector3(0.028, 0.3, 0.02), Vector3(0, 0, 0.022), "haunted_iron", eye)
		var lid := pivot(Vector3(0, 0.165, 0.035), eye)
		cylinder(0.158, 0.02, Vector3(0, -0.165, 0), "haunted_under_castiron", lid).rotation.x = PI / 2.0
		_lids.append(lid)


func _make_gauge() -> void:
	var dial := pivot(GAUGE)
	cylinder(0.15, 0.06, Vector3.ZERO, "haunted_brass", dial).rotation.x = PI / 2.0
	cylinder(0.13, 0.064, Vector3(0, 0, 0.002), "#e8dfc6 r0.4", dial).rotation.x = PI / 2.0
	var marks: Array[String] = ["ASLEEP", "COLD", "WARM", "FOND", "FIERCE"]
	for i: int in 5:
		var a := lerpf(2.1, -2.1, i / 4.0)
		words(marks[i], 0.021, Vector3(-sin(a) * 0.086, cos(a) * 0.086, 0.036), Color("2a2018"), "serif_bold", dial)
	_needle = pivot(Vector3(0, 0, 0.042), dial)
	box(Vector3(0.007, 0.085, 0.002), Vector3(0, 0.03, 0), "#8a1f16 r0.5", _needle)
	cylinder(0.012, 0.01, Vector3.ZERO, "haunted_brass", _needle).rotation.x = PI / 2.0


func _make_pipes() -> void:
	var signs: Array[String] = ["UPSTAIRS", "CHAPEL", "CRYPT"]
	for i: int in 3:
		var at := PIPES + Vector3(0, 1.66 - i * 0.42, 0.17)
		var wheel := pivot(at)
		tube(_ring(0.1, 20), 0.012, "#7a2018 r0.45", wheel)
		for spoke: int in 3:
			var bar := box(Vector3(0.19, 0.014, 0.01), Vector3.ZERO, "#7a2018 r0.45", wheel)
			bar.rotation.z = PI * spoke / 3.0
		cylinder(0.018, 0.12, Vector3(0, 0, -0.05), "haunted_iron", wheel).rotation.x = PI / 2.0
		_wheels.append(wheel)
		box(Vector3(0.25, 0.06, 0.008), at + Vector3(0.0, -0.165, -0.02), "haunted_brass")
		words(signs[i], 0.036, at + Vector3(0.0, -0.165, -0.012), Color("1c140c"), "serif_bold")
		handle("Send steam to the " + signs[i].to_lower() if i > 0 else "Send steam upstairs", Vector3(0.3, 0.36, 0.2), at, func(_by: Player) -> void: _open_valve(i))
	_lever = pivot(DRAFT + Vector3(0, 0, 0.06))
	box(Vector3(0.03, 0.42, 0.016), Vector3(0, 0.17, 0), "haunted_iron", _lever)
	ball(0.032, Vector3(0, 0.4, 0), "haunted_brass", _lever)
	words("OPEN", 0.04, DRAFT + Vector3(0.24, 0.06, 0.02), Color("c2a05a"), "serif_bold")
	words("SHUT", 0.04, DRAFT + Vector3(-0.24, 0.06, 0.02), Color("c2a05a"), "serif_bold")
	words("DRAFT", 0.05, DRAFT + Vector3(0, -0.17, 0.02), Color("c2a05a"), "serif_bold")
	handle("Pull the draft lever", Vector3(0.6, 0.6, 0.2), DRAFT + Vector3(0, 0.12, 0.08), func(_by: Player) -> void: _set_draft(not draft_open))


func _make_ash_door() -> void:
	rounded(Vector3(0.5, 0.2, 0.05), 0.012, ASH, "haunted_under_castiron")
	cylinder(0.012, 0.2, ASH + Vector3(0, 0, 0.05), "haunted_brass").rotation.z = PI / 2.0
	words("ASH", 0.045, ASH + Vector3(0, 0.055, 0.028), Color("c2a05a"), "serif_bold")
	handle("Rake out the ash", Vector3(0.56, 0.24, 0.14), ASH + Vector3(0, 0, 0.04), _rake)
	words("DID NOT BURN", 0.05, SHELF + Vector3(0, -0.075, 0.115), Color("c2a05a"), "serif_bold")
	var y := SHELF + Vector3(0, 0.02, 0)
	for i: int in FINDS.size():
		_finds.append(pivot(y + Vector3(-0.42 + i * 0.17, 0, 0)))
	var ring := tube(_ring(0.011, 16), 0.0022, "#d8a848 r0.2 m1", _finds[0])
	ring.position.y = 0.0135
	_finds[0].scale = Vector3.ONE * 2.0
	tube([Vector3(0, 0, 0), Vector3(0, 0.05, 0), Vector3(0.006, 0.07, 0)], 0.012, "#efe6da r0.2", _finds[1])
	for i: int in 4:
		tube([Vector3(0.006 + (i - 1.5) * 0.007, 0.07, 0), Vector3(0.008 + (i - 1.5) * 0.009, 0.1, 0.004)], 0.0036, "#efe6da r0.2", _finds[1])
	tube([Vector3(-0.035, 0.005, 0), Vector3(0.035, 0.005, 0)], 0.004, "haunted_iron", _finds[2])
	var bow := tube(_ring(0.015, 14), 0.0035, "haunted_iron", _finds[2])
	bow.position = Vector3(-0.048, 0.005, 0)
	bow.rotation.x = PI / 2.0
	box(Vector3(0.012, 0.004, 0.018), Vector3(0.028, 0.005, 0.011), "haunted_iron", _finds[2])
	ball(0.015, Vector3(0, 0.015, 0), "#f2efe6 r0.05", _finds[3])
	ball(0.0075, Vector3(0, 0.017, 0.0092), "#3a6a8a r0.05", _finds[3])
	ball(0.0035, Vector3(0, 0.018, 0.0142), "#0a0a0a r0.05", _finds[3])
	for half: float in [0.0, 1.0]:
		for i: int in 9:
			var a := lerpf(-1.3, 1.3, i / 8.0)
			rounded(Vector3(0.0085, 0.01, 0.005), 0.002, Vector3(sin(a) * 0.026, 0.012 + half * 0.012, cos(a) * 0.026 - 0.01), "#efe8d2 r0.2", _finds[4]).rotation.y = a
		tube([Vector3(-0.026, 0.005 + half * 0.026, -0.004), Vector3(-0.016, 0.005 + half * 0.026, 0.012), Vector3(0.016, 0.005 + half * 0.026, 0.012), Vector3(0.026, 0.005 + half * 0.026, -0.004)], 0.0055, "#b8605a r0.35", _finds[4])
	box(Vector3(0.09, 0.001, 0.06), Vector3(0, 0.002, 0), "#e8dcc0 r0.9", _finds[5])
	box(Vector3(0.03, 0.003, 0.03), Vector3(0, 0.003, 0), "#7a1f1c r0.4", _finds[5])


func _glowing(color: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color.darkened(0.6)
	made.emission_enabled = true
	made.emission = color
	return made


func _plate(size: Vector2) -> QuadMesh:
	var sheet := QuadMesh.new()
	sheet.size = size
	return sheet


func _ring(radius: float, count: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for i: int in count + 1:
		points.append(Vector3(cos(TAU * i / count), sin(TAU * i / count), 0) * radius)
	return points
