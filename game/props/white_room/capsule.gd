class_name WhiteRoomCapsule
extends WhiteRoomProp
## A capsule for one person, standing indoors with nothing to say how. It can be
## sat in, and everything on its panel works. +Z is the window, +X the hatch.
##
## Another stands in the stores later. The two share their state through the
## room's memory, so it is always the same capsule.

const LINE := "white_room_capsule/"
const MEMORY := "capsule"
const STATIONS := 9
const TABLE := 6 # The radio setting where somebody is having dinner.
const AIR_STEP := 0.15
const AIR_LEAST := 0.35
const SONG_COST := 0.62 / 35.0 # Battery each second.
const WINDING := 0.25
const AGE_YEARS: Array[int] = [0, 26, 71, 74]
const EYE := Vector3(0, 1.54, -0.2)

@export var tagged := false

var cabin := true
var flood := false
var hatch := false
var air := 0.8
var battery := 1.0
var radio := false
var tuned := 2
var visits := 0
var asked := 0
var helped := 0
var seat: Seat
var song: WhiteRoomCapsuleSong
var panel: WhiteRoomCapsulePanel

var _body: WhiteRoomCapsuleBody
var _voice: Voice
var _lamp: OmniLight3D
var _strips: Array[MeshInstance3D] = []
var _carrier: AudioStreamPlayer3D
var _table: AudioStreamPlayer3D
var _static: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _outside: Interactable
var _climb: Interactable
var _leaf: Interactable
var _solid_leaf: StaticBody3D
var _swing: Tween
var _shown_air := 0.8
var _checking := 0
var _was_seated := false
var _ran := 0.0
var _open := 0.0


func _ready() -> void:
	middle = Vector3(0, 1.3, 0)
	room_needed = 2.6
	_body = WhiteRoomCapsuleBody.new()
	add_child(_body)
	_furnish()
	_doors()
	_voice = Voice.add_to(self, Vector3(0, 2.0, 0.4), -3.0)
	_voice.max_distance = 9.0
	_voice.earshot = 3.0
	_voice.said.connect(_on_said)
	song = WhiteRoomCapsuleSong.new()
	song.position = Vector3(0, 1.0, 0.6)
	add_child(song)
	song.finished.connect(func() -> void:
		panel.light(&"sing", false)
		_save())
	_carrier = loop("loop_white_room_capsule_carrier", Vector3(-0.58, 1.16, 0.22), -12.0, 5.0)
	_table = loop("loop_white_room_capsule_table", Vector3(-0.58, 1.16, 0.22), -3.0, 6.0)
	_static = loop("loop_white_room_capsule_static", Vector3(-0.58, 1.16, 0.22), -26.0, 4.0)
	_hum = loop("loop_white_room_capsule_hum", Vector3(0, 0.7, 0.4), -22.0, 4.0)
	if tagged:
		var tag := Document.new()
		tag.name = "Tag"
		tag.text = LINE + "tag"
		tag.lying = false
		add_child(tag)
		tag.transform = WhiteRoomCapsuleKit.facing(56.0, 1.0, 1.36)
		tube([tag.position + Vector3(0, 0.05, 0), WhiteRoomCapsuleKit.around(56.0, 0.955, 1.5)], 0.0015, "#c9b98a r0.9")
	_show_all()
	panel.show_clock(_clock())
	live()


func _grow_old(_age: int, _instant: bool) -> void:
	if room.memory.has(MEMORY):
		_load(room.memory[MEMORY])
	if not here:
		song.stop()
		_voice.stop()
		for speaker: AudioStreamPlayer3D in [_hum, _carrier, _table, _static]:
			speaker.stop()
	_show_all()


func is_occupied() -> bool:
	return seat.sitter != null


## The capsule is big, so all of it must be out of sight, and nobody near.
func _on_aged(age: int) -> void:
	var waiting := _wanted >= 0
	_wanted = age
	while not waiting and is_inside_tree():
		if (_wanted >= first and _wanted <= last) == here or not is_in_the_way():
			var to := _wanted
			_wanted = -1
			_change(to, false)
			return
		await get_tree().create_timer(0.3, false).timeout


## True while its coming or going would be noticed.
func is_in_the_way() -> bool:
	if is_occupied():
		return true
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and (player.global_position * Vector3(1, 0, 1)).distance_to(global_position * Vector3(1, 0, 1)) < room_needed:
		return true
	var behind_glass := room != null and room.player_place() == "gallery" and first == WhiteRoom.ARRIVED
	var across := camera.global_basis.x
	for side: float in [-1.0, 0.0, 1.0]:
		for height: float in [0.15, 1.3, 2.5]:
			var point := global_position + Vector3(across.x, 0, across.z).normalized() * side * 1.1 + Vector3.UP * height
			if not camera.is_position_in_frustum(point):
				continue
			var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(query)
			if behind_glass or hit.is_empty() or hit.collider == self:
				return true
	return false


# --- Making it ---

func _furnish() -> void:
	seat = Seat.new()
	seat.name = "Seat"
	seat.size = Vector3(0.1, 0.1, 0.1)
	seat.position = EYE - Seat.EYE
	add_child(seat)
	seat.collision_layer = 0 # It is reached by climbing in.
	panel = WhiteRoomCapsulePanel.new()
	add_child(panel)
	panel.build(self)
	panel.used.connect(_on_used)
	for angle: float in [-24.0, 24.0]:
		var strip := rounded(Vector3(0.22, 0.03, 0.02), 0.009, Vector3.ZERO, "#e9e4d2 r0.5")
		strip.transform = WhiteRoomCapsuleKit.facing(angle, 0.775, 2.06)
		_strips.append(strip)
	_lamp = lamp(Vector3(0, 1.98, 0.15), Color(1.0, 0.85, 0.62), 0.55, 1.5)
	var shelf := rounded(Vector3(0.2, 0.02, 0.25), 0.006, Vector3(-0.5, 0.95, -0.02), "#59645d r0.7")
	shelf.basis = Basis.from_euler(Vector3(0.35, PI + 0.9, 0))
	var book := Document.new()
	book.name = "Logbook"
	book.text = LINE + "logbook"
	add_child(book)
	book.transform = Transform3D(shelf.basis, shelf.position + shelf.basis.y * 0.022)
	rounded(Vector3(0.16, 0.018, 0.21), 0.004, shelf.position + shelf.basis.y * 0.0125, "#6b3f24 r0.7").basis = shelf.basis


func _doors() -> void:
	var front := WhiteRoomCapsuleKit.facing(90.0, 0.96, 1.3)
	_outside = handle("Open the hatch", Vector3(0.78, 1.3, 0.16), front.origin, func(_player: Player) -> void: set_hatch(true))
	_outside.basis = front.basis
	_climb = handle("Climb in", Vector3(0.78, 1.3, 0.16), front.origin, func(player: Player) -> void: seat.use(player))
	_climb.basis = front.basis
	var leaf_middle := WhiteRoomCapsuleKit.around(90.0, 0.87, 1.3) - WhiteRoomCapsuleBody.hinge()
	_leaf = handle("Shut the hatch", Vector3(0.74, 1.25, 0.14), leaf_middle, func(_player: Player) -> void: set_hatch(false), _body.door)
	_leaf.basis = front.basis
	_solid_leaf = StaticBody3D.new()
	_solid_leaf.position = leaf_middle
	_solid_leaf.basis = front.basis
	_solid_leaf.collision_layer = 0
	_body.door.add_child(_solid_leaf)
	Blocks.add_shape(_solid_leaf, "Shape", Vector3(0.74, 1.25, 0.08), Vector3.ZERO)


# --- Using it ---

func _on_used(control: StringName) -> void:
	sound("white_room_capsule_wind" if control == &"wind" else "switch", panel.position + Vector3(0, 1.1, 0.5), -10.0)
	match control:
		&"cabin":
			cabin = not cabin
		&"flood":
			flood = not flood
			if flood:
				_say("flood_on")
		&"hatch":
			set_hatch(not hatch)
		&"air_up":
			sound("white_room_capsule_air_in", Vector3(0, 0.8, 0.5), -9.0)
			if air >= 0.999:
				_say("air_full")
			air = minf(air + AIR_STEP, 1.0)
		&"air_down":
			sound("white_room_capsule_air_out", Vector3(0, 0.8, 0.5), -9.0)
			if air <= AIR_LEAST + 0.001:
				_say("air_low")
			air = maxf(air - AIR_STEP, AIR_LEAST)
		&"check":
			_check()
		&"help":
			helped += 1
			_say("help_%d" % ((helped - 1) % 4 + 1))
		&"sing":
			_sing()
		&"wind":
			panel.turn_crank()
			battery = minf(battery + WINDING, 1.0)
			if battery >= 1.0:
				_say("wound")
		&"radio":
			radio = not radio
		&"tune_down", &"tune_up":
			radio = true
			tuned = posmod(tuned + (1 if control == &"tune_up" else -1), STATIONS)
			if tuned == TABLE:
				_say("table")
		&"ask":
			sound("white_room_capsule_ping", Vector3(-0.66, 1.56, 0.24), -10.0)
			var pulse := create_tween()
			pulse.tween_method(panel.pulse, 0.0, 1.0, 0.25)
			pulse.tween_method(panel.pulse, 1.0, 0.0, 0.6)
			asked += 1
			_say("contact" if asked == 1 else "contact_again")
	_show_all()
	_save()


func set_hatch(open: bool) -> void:
	if hatch == open:
		return
	hatch = open
	sound("white_room_capsule_hatch_open" if open else "white_room_capsule_hatch_shut", Vector3(0.9, 1.3, 0), -5.0)
	if is_occupied():
		_say("hatch_open" if open else "hatch_shut")
	if _swing != null:
		_swing.kill()
	_swing = create_tween().set_trans(Tween.TRANS_SINE)
	_swing.tween_method(_swing_to, _open, 1.0 if open else 0.0, 0.9)
	_show_all()
	_save()


func _swing_to(share: float) -> void:
	_open = share
	_body.swing(share)


## One press begins the list, and another ends it.
func _check() -> void:
	if _checking > 0:
		_checking = 0
		_voice.quiet()
		return
	song.stop()
	_checking = 1
	_voice.speak(LINE + "check_1")


func _on_said(line: String) -> void:
	if line == LINE + "sing" and is_occupied():
		song.start(battery)
		panel.light(&"sing", true)
		fact("white_room_song")
	elif _checking > 0 and line == LINE + "check_%d" % _checking:
		_checking = _checking + 1 if _checking < 6 and is_occupied() else 0
		if _checking > 0:
			_voice.speak(LINE + "check_%d" % _checking)
		panel.light(&"check", _checking > 0)


func _sing() -> void:
	if song.playing:
		song.stop()
	elif battery < 0.05:
		_say("sing_flat")
	else:
		_say("sing")


func _say(id: String) -> void:
	if song.playing or not here:
		return
	_checking = 0
	_voice.speak(LINE + id)


func _process(delta: float) -> void:
	if not here:
		return
	_shown_air = lerpf(_shown_air, air, 1.0 - exp(-1.6 * delta))
	_ran += delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var away := player.global_position.distance_to(global_position) if player != null else INF
	if song.playing:
		battery = maxf(battery - SONG_COST * delta, 0.0)
		song.follow(battery, delta)
		if battery <= 0.0:
			song.stop()
			_say("sing_flat")
	_sit()
	if away < 5.0:
		# A needle is never quite still.
		panel.point(&"air", _shown_air + 0.004 * sin(_ran * 7.0))
		panel.point(&"battery", battery)
		panel.show_clock(_clock())
	_play(_hum, away < 4.0)
	_play(_carrier, radio and away < 5.0 and tuned != TABLE)
	_play(_table, radio and away < 6.0 and tuned == TABLE)
	_play(_static, radio and away < 4.0)
	# The open hatch is only solid once nobody would be caught in it.
	var solid := _open > 0.99 and player != null and (_solid_leaf.collision_layer == 1 or player.global_position.distance_to(_solid_leaf.global_position * Vector3(1, 0, 1) + Vector3.UP * player.global_position.y) > 0.8)
	_solid_leaf.collision_layer = 1 if solid else 0


func _sit() -> void:
	if is_occupied() == _was_seated:
		return
	_was_seated = is_occupied()
	if _was_seated:
		visits += 1
		fact("white_room_capsule")
		_say("welcome" if visits == 1 else "welcome_back")
	else:
		if not hatch: # Nobody is ever shut in.
			set_hatch(true)
		_say("goodbye")
	_show_all()
	_save()


func _play(speaker: AudioStreamPlayer3D, wanted: bool) -> void:
	if wanted and not speaker.playing:
		speaker.play()
	elif speaker.playing and not wanted:
		speaker.stop()


## Years, days and the time since the capsule left, by its own count.
func _clock() -> String:
	var age := room.age if room != null else 0
	var years := 41_306_522 + AGE_YEARS[age] + (room.lives * 97 if room != null else 0)
	var seconds := int(_ran) + 51_731
	return "%d Y  %03d D  %02d:%02d:%02d" % [years, 211 + seconds / 86400, seconds / 3600 % 24, seconds / 60 % 60, seconds % 60]


func _show_all() -> void:
	var seated := is_occupied()
	_outside.enabled = not hatch
	_climb.enabled = hatch
	_leaf.enabled = hatch and not seated
	for one: Interactable in [_outside, _climb]:
		one.collision_layer = Interactable.LAYER if one.enabled and not seated and here else 0
	panel.controls[&"hatch"].prompt = "Shut the hatch" if hatch else "Open the hatch"
	panel.pull_lever(hatch)
	panel.light(&"cabin", cabin)
	panel.light(&"flood", flood)
	panel.light(&"radio", radio)
	panel.light(&"check", _checking > 0)
	panel.show_radio("SET %d   %s" % [tuned + 1, "CARRIER" if tuned != TABLE else "TABLE"] if radio else "OFF", tuned / float(STATIONS - 1))
	panel.show_contacts("CONTACTS 1\nTHIMBLE  0.0 KM" if asked > 0 else "CONTACTS ?")
	_lamp.visible = cabin
	for strip: MeshInstance3D in _strips:
		strip.material_override = Blocks.material("#ffe2b0 g2.2") if cabin else null
	_body.flood(flood)


func _save() -> void:
	if room == null or not room.is_restored:
		return
	room.memory[MEMORY] = {"cabin": cabin, "flood": flood, "hatch": hatch, "air": air, "battery": battery,
			"radio": radio, "tuned": tuned, "visits": visits, "asked": asked, "helped": helped, "ran": _ran}


func _load(state: Dictionary) -> void:
	cabin = state.cabin
	flood = state.flood
	hatch = state.hatch
	air = state.air
	battery = state.battery
	radio = state.radio
	tuned = int(state.tuned)
	visits = int(state.visits)
	asked = int(state.asked)
	helped = int(state.helped)
	_ran = maxf(_ran, state.ran)
	_shown_air = air
	if _swing != null:
		_swing.kill()
	_swing_to(1.0 if hatch else 0.0)
