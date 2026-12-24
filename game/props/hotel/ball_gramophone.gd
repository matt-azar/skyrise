class_name HotelBallGramophone
extends Prop
## The ballroom's great gramophone. It runs on a spring, so it needs winding.
## When a record is over, one chair may stand a little away from where it was.

const GROUP := &"hotel_gramophone"
const RECORDS: Array[Dictionary] = [
	{"id": "loop_hotel_waltz", "title": "The Long Way Down", "kind": "waltz", "label": "#8a2030 r0.5"},
	{"id": "loop_hotel_foxtrot", "title": "Mezzanine Moon", "kind": "foxtrot", "label": "#1f5a48 r0.5"},
	{"id": "loop_hotel_tango", "title": "Nobody's Tango", "kind": "tango", "label": "#2a3a6e r0.5"},
	{"id": "loop_hotel_blank", "title": "", "kind": "record with no label", "label": "#e8dfc8 r0.7"},
]
const SPRING := 200.0
const RUN_DOWN := 9.0
const PLATTER := Vector3(0, 0.99, 0.06)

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
	set_process(false)
	_move_chair()


func wind() -> void:
	spring = SPRING
	sound("hotel_crank", _crank.position, -6.0)
	var turn := create_tween()
	turn.tween_property(_crank, "rotation:x", _crank.rotation.x - TAU * 2.0, 1.3)


func _tell() -> void:
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.tell(&"gramophone", {"playing": playing, "record": RECORDS[record].kind})


func _show() -> void:
	_label.material_override = Blocks.material(RECORDS[record].label)
	for i: int in _sleeves.size():
		_sleeves[i].position.z = 0.315 + (0.02 if i == record else 0.0)


func _process(delta: float) -> void:
	spring -= delta
	var pace := clampf(spring / RUN_DOWN, 0.05, 1.0) ** 0.6
	_disc.rotation.y -= delta * 8.2 * pace
	_music.pitch_scale = maxf(pace, 0.25)
	if spring <= 0.4:
		stop()


func _move_chair() -> void:
	var chairs := get_tree().get_nodes_in_group(HotelBallChair.GROUP)
	var hotel := Hotel.of(self)
	if chairs.is_empty() or hotel == null:
		return
	var chair := chairs.pick_random() as HotelBallChair
	if not hotel.is_watched(chair.global_position + Vector3.UP * 0.5):
		chair.shift()
