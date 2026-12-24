class_name HotelBallGramophone
extends Prop
## The ballroom's great gramophone. It runs on a spring, so it needs winding.
##
## While it plays, someone dances wherever the player isn't looking, and the
## chairs and glasses don't stay quite where they were.

const GROUP := &"hotel_gramophone"
const RECORDS: Array[Dictionary] = [
	{"id": "loop_hotel_waltz", "title": "The Long Way Down", "kind": "waltz", "beat": 60.0 / 88.0, "bar": 3, "label": "#8a2030 r0.5"},
	{"id": "loop_hotel_foxtrot", "title": "Mezzanine Moon", "kind": "foxtrot", "beat": 60.0 / 132.0, "bar": 4, "label": "#1f5a48 r0.5"},
	{"id": "loop_hotel_tango", "title": "Nobody's Tango", "kind": "tango", "beat": 60.0 / 124.0, "bar": 4, "label": "#2a3a6e r0.5"},
	{"id": "loop_hotel_blank", "title": "", "kind": "record with no label", "beat": 60.0 / 88.0, "bar": 3, "label": "#e8dfc8 r0.7"},
]
const SPRING := 200.0
const RUN_DOWN := 9.0
const PLATTER := Vector3(0, 0.99, 0.06)
const FLOOR := Rect2(-15.5, -13.2, 17.5, 6.4) # Where they dance, on the plan.

var record := 0
var playing := false
var spring := SPRING

var _disc: Node3D
var _label: MeshInstance3D
var _arm: Node3D
var _crank: Node3D
var _music: AudioStreamPlayer3D
var _sleeves: Array[Node3D] = []
var _start: Interactable
var _wind: Interactable
var _beat := 0.0
var _steps := 0
var _dancer := 0.0
var _shift := 3.0
var _company := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_disc = pivot(PLATTER)
	cylinder(0.15, 0.012, Vector3(0, 0.006, 0), "hotel_velvet_green", _disc)
	cylinder(0.127, 0.004, Vector3(0, 0.014, 0), "#101014 r0.25", _disc)
	_label = cylinder(0.045, 0.0045, Vector3(0, 0.0145, 0), "#8a2030 r0.5", _disc)
	box(Vector3(0.03, 0.001, 0.006), Vector3(0.025, 0.0172, 0), "hotel_gold", _disc)
	cylinder(0.004, 0.02, Vector3(0, 0.02, 0), "chrome", _disc)
	_arm = pivot(Vector3(0.2, 1.04, -0.12))
	tube([Vector3.ZERO, Vector3(-0.05, 0.03, 0.1), Vector3(-0.09, 0.01, 0.2)], 0.012, "hotel_gold", _arm)
	cylinder(0.026, 0.016, Vector3(-0.09, -0.002, 0.215), "hotel_gold", _arm).rotation.z = 0.5
	_crank = pivot(Vector3(0.405, 0.72, 0.05))
	tube([Vector3.ZERO, Vector3(0.05, 0, 0), Vector3(0.055, -0.13, 0)], 0.009, "hotel_brass", _crank)
	cylinder(0.014, 0.08, Vector3(0.09, -0.13, 0), "hotel_walnut", _crank).rotation.z = PI / 2.0
	_wind = handle("Wind the gramophone", Vector3(0.16, 0.26, 0.16), Vector3(0.48, 0.67, 0.05), func(_player: Player) -> void: wind())
	_start = handle("Start the record", Vector3(0.5, 0.12, 0.42), PLATTER + Vector3(0, 0.05, 0.02), func(_player: Player) -> void: toggle())
	for i: int in RECORDS.size():
		var at := Vector3(-0.24 + i * 0.16, 0.42, 0.315)
		var sleeve := pivot(at)
		sleeve.rotation.x = -0.14
		box(Vector3(0.145, 0.27, 0.008), Vector3(0, 0, 0), ["#6a1c28 r0.7", "#1c4a3c r0.7", "#22305c r0.7", "#b9ad94 r0.8"][i], sleeve)
		words(["WALTZ", "FOXTROT", "TANGO", ""][i], 0.026, Vector3(0, 0.09, 0.005), Color("e8c987"), "deco", sleeve)
		var mark := cylinder(0.035, 0.002, Vector3(0, -0.02, 0.004), RECORDS[i].label, sleeve)
		mark.rotation.x = PI / 2.0
		_sleeves.append(sleeve)
		var title := String(RECORDS[i].title)
		handle("Play “%s,” a %s" % [title, RECORDS[i].kind] if not title.is_empty() else "Play the record with no label", Vector3(0.15, 0.28, 0.05), at + Vector3(0, 0, 0.02), func(_player: Player) -> void: play_record(i))
	_music = loop("loop_hotel_waltz", Vector3(0, 1.75, 0.3), 2.0, 45.0)
	_music.unit_size = 7.0
	_show()
	set_process(false)


func capture() -> Variant:
	return record


func restore(state: Variant) -> void:
	record = int(state)
	_show()


static func near(node: Node) -> HotelBallGramophone:
	return node.get_tree().get_first_node_in_group(GROUP) as HotelBallGramophone


func play_record(which: int) -> void:
	record = which
	_show()
	start()


func toggle() -> void:
	if playing:
		stop()
	else:
		start()


func start() -> void:
	if spring < RUN_DOWN + 1.0:
		Captions.say(self, "It needs winding.")
		sound("click", PLATTER, -10.0)
		return
	playing = true
	_beat = 0.0
	_steps = 0
	_shift = 3.0
	_music.stream = Sounds.stream(String(RECORDS[record].id))
	_music.pitch_scale = 1.0
	sound("hotel_needle", PLATTER, -8.0)
	_music.play()
	_start.prompt = "Lift the needle"
	create_tween().tween_property(_arm, "rotation:y", -0.35, 0.4)
	set_process(true)
	fact("hotel_gramophone")
	_tell()


func stop() -> void:
	playing = false
	_music.stop()
	_start.prompt = "Start the record"
	create_tween().tween_property(_arm, "rotation:y", 0.0, 0.5)
	_tell()
	set_process(_company > 0.5)


func wind() -> void:
	spring = SPRING
	sound("hotel_crank", _crank.position, -6.0)
	var turn := create_tween()
	turn.tween_property(_crank, "rotation:x", _crank.rotation.x - TAU * 2.0, 1.3)


## Lets the dancers in without music. From the lighting board.
func set_company(amount: float) -> void:
	_company = amount
	if amount > 0.5:
		set_process(true)


func _tell() -> void:
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.tell(&"gramophone", {"playing": playing, "record": RECORDS[record].kind})


func _show() -> void:
	_label.material_override = Blocks.material(RECORDS[record].label)
	for i: int in _sleeves.size():
		_sleeves[i].position.z = 0.315 + (0.02 if i == record else 0.0)


func _process(delta: float) -> void:
	var pace := 1.0
	if playing:
		spring -= delta
		pace = clampf(spring / RUN_DOWN, 0.05, 1.0) ** 0.6
		_disc.rotation.y -= delta * 8.2 * pace
		_music.pitch_scale = maxf(pace, 0.25)
		if spring <= 0.4:
			stop()
			return
	elif _company <= 0.5:
		set_process(false)
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or absf(player.global_position.y - global_position.y) > 2.5 or player.global_position.distance_to(global_position) > 32.0:
		return
	_beat += delta * pace
	var length := float(RECORDS[record].beat)
	if _beat >= length:
		_beat = fmod(_beat, length)
		_dance(player, length)
	_shift -= delta
	if _shift <= 0.0:
		_shift = randf_range(3.0, 6.0)
		_move_something(player)


## A step for each beat, going round the floor, but only out of sight.
func _dance(player: Player, length: float) -> void:
	_steps += 1
	var turn := _steps * 0.21 * (length / 0.6)
	_dancer = turn
	var middle := FLOOR.get_center()
	var on_floor := Vector3(middle.x + cos(turn) * FLOOR.size.x * 0.4, 0, middle.y + sin(turn) * FLOOR.size.y * 0.36)
	var at := (get_parent() as Node3D).to_global(Vector3(on_floor.x, position.y, on_floor.z))
	var hotel := Hotel.of(self)
	if hotel != null and hotel.is_watched(at + Vector3.UP * 0.4) or at.distance_to(player.global_position) < 1.6:
		return
	var strong := _steps % int(RECORDS[record].bar) == 1
	for foot: float in [0.0, 0.06]:
		Sounds.play(self, "step_hard_%d" % randi_range(0, 7), to_local(at) + Vector3(foot * 4, 0, 0), -17.0 if strong else -22.0, randf_range(1.0, 1.25))
	get_tree().call_group(&"hotel_confetti", &"tread", at, 0.13)


func _move_something(player: Player) -> void:
	var things := get_tree().get_nodes_in_group(&"hotel_ball_restless")
	if things.is_empty():
		return
	var hotel := Hotel.of(self)
	for i: int in 6:
		var thing := things.pick_random() as Node3D
		var far := thing.global_position.distance_to(player.global_position)
		if far > 1.9 and (hotel == null or not hotel.is_watched(thing.global_position + Vector3.UP * 0.5)):
			thing.call(&"shift")
			if far < 7.0:
				Sounds.play(thing, "hotel_glass" if thing is HotelBallTable else "step_hard_3", Vector3.ZERO, -20.0, 0.6 if not thing is HotelBallTable else 1.0)
			return
