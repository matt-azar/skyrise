class_name HauntedCasket
extends HauntedProp
## A coffin for sale. It opens, and it can be tried. Whoever lies down has the lid
## closed for them, and after a while somebody knocks.
##
## Upright ones stand against a wall behind them and open like a door.

const KNOCK_AFTER := 7.0
const LINES: Array[String] = ["in_there_1", "in_there_2", "in_there_3", "in_there_4", "in_there_5"]
const PARTICULAR := &"haunted_particular"

static var _next_line := 0

@export var model := "commuter"
@export var upright := false

var coffin: HauntedCoffin
var is_open := false

var _handle: Interactable
var _station: PropStation
var _voice: Voice
var _lamp: OmniLight3D
var _muffle: AudioEffectLowPassFilter
var _until := 0.0
var _knocks := 0
var _tween: Tween
var _open := 0.0
var _was_open := false


func _ready() -> void:
	remember()
	coffin = HauntedCoffin.create(model)
	add_child(coffin)
	if upright:
		coffin.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, coffin.long / 2.0 + 0.06, 0.02))
		box(Vector3(0.8, 0.05, 0.5), Vector3(0, 0.025, 0.25), "haunted_wood")
	else:
		coffin.position.y = 0.42 if position.y > 0.05 else 0.54
		_trestles(coffin.position.y)
	var wide: float = maxf(coffin.model.wide[0], coffin.model.wide[1])
	_handle = handle("Open the lid", Vector3(wide + 0.04, 0.1, coffin.long), Vector3(wide / 2.0, 0.03, 0), func(_by: Player) -> void: swing(not is_open), coffin.lid)
	if model == "yours":
		add_to_group(PARTICULAR)
	if coffin.model.has("refuses"):
		var inside := handle("Try it" if not upright else "Step in", Vector3(wide - 0.1, 0.1, coffin.long - 0.2), Vector3(0, 0.12, 0), func(_by: Player) -> void: _refuse(), coffin)
		inside.position.y = 0.12
	else:
		_make_station(wide)
	set_process(false)


func _trestles(high: float) -> void:
	var half := coffin.long * 0.3
	for z: float in [-half, half]:
		box(Vector3(0.5, 0.05, 0.07), Vector3(0, high - 0.03, z), "haunted_wood")
		box(Vector3(0.03, 0.03, 0.03), Vector3(0, high - 0.06, z), "haunted_wood")
		for way: float in [-1.0, 1.0]:
			for lean: float in [-0.1, 0.1]:
				tube([Vector3(way * 0.2, high - 0.05, z), Vector3(way * 0.24, 0, z + lean)], 0.018, "haunted_wood")
			tube([Vector3(way * 0.23, high * 0.35, z - 0.066), Vector3(way * 0.23, high * 0.35, z + 0.066)], 0.01, "haunted_wood")
		tube([Vector3(-0.225, high * 0.42, z), Vector3(0.225, high * 0.42, z)], 0.012, "haunted_wood")
	tube([Vector3(0, high * 0.42, -half), Vector3(0, high * 0.42, half)], 0.014, "haunted_wood")
	HauntedJoin.merge(self)


func _make_station(wide: float) -> void:
	_station = PropStation.new()
	_station.name = "Station"
	_station.prompt = "Stand in it" if upright else "Lie down in it"
	_station.hint = "[Space]  %s      [Esc]  Get out" % ("Ring the bell" if coffin.model.get("bell", false) else "Knock")
	_station.field_of_view = 76.0
	coffin.add_child(_station)
	_station.position = Vector3(0, 0.1, 0)
	Blocks.add_shape(_station, "Shape", Vector3(wide - 0.12, 0.1, coffin.long - 0.2), Vector3.ZERO)
	_station.view = Marker3D.new()
	_station.add_child(_station.view)
	var x := 0.27 if coffin.model.get("partition", false) else 0.0
	_station.view.transform = Transform3D(Basis.looking_at(Vector3(0, 1, 0.42), Vector3.FORWARD), Vector3(x, 0.03, -coffin.long / 2.0 + 0.27))
	_station.began.connect(_lie_down)
	_station.finished.connect(_get_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _open < 0.1:
			knock())
	_lamp = lamp(Vector3(x, 0.12, -coffin.long / 2.0 + 0.55), Color("ffca90"), 0.0, 0.9, coffin)
	_lamp.visible = false
	_enable()


func _enable() -> void:
	if _station != null:
		_station.collision_layer = Interactable.LAYER if is_open else 0


func swing(now: bool, heard := true) -> void:
	is_open = now
	_handle.prompt = "Close the lid" if now else "Open the lid"
	_enable()
	_move(1.0 if now else 0.0, 1.1 if heard else 0.0)
	if heard:
		sound("haunted_trade_lid_open" if now else "haunted_trade_lid_close", Vector3(0, 0.9, 0), -8.0, randf_range(0.9, 1.15))


func _move(to: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	if seconds <= 0.0 or not is_inside_tree():
		_set_open(to)
		return
	_tween = create_tween()
	_tween.tween_method(_set_open, _open, to, seconds).set_trans(Tween.TRANS_SINE)


func _set_open(to: float) -> void:
	_open = to
	coffin.open_to(to)


func _refuse() -> void:
	Captions.say(self, coffin.model.refuses)


# --- Inside


func _lie_down() -> void:
	_was_open = is_open
	_knocks = 0
	_until = KNOCK_AFTER
	sound("curtain", Vector3(0, 0.8, 0), -16.0, 0.8)
	await get_tree().create_timer(1.3).timeout
	if not _station.in_use():
		return
	_move(0.0, 2.2)
	sound("haunted_trade_lid_open", Vector3(0, 0.9, 0), -10.0, 0.85)
	await get_tree().create_timer(2.2).timeout
	if not _station.in_use():
		return
	sound("haunted_trade_lid_close", Vector3(0, 0.9, 0), -6.0)
	_lamp.visible = true
	create_tween().tween_property(_lamp, ^"light_energy", 0.35, 3.0)
	_quiet_the_room(true)
	set_process(true)


func _get_up() -> void:
	set_process(false)
	_quiet_the_room(false)
	FloorManager.when_complete(_open_up)


func _open_up() -> void:
	if not is_inside_tree():
		return
	_lamp.visible = false
	_lamp.light_energy = 0.0
	is_open = true
	_enable()
	_handle.prompt = "Close the lid"
	_move(1.0, 0.7)
	sound("haunted_trade_lid_open", Vector3(0, 0.9, 0), -12.0, 1.2)


## The rest of the building sounds far away from in here.
func _quiet_the_room(on: bool) -> void:
	Sounds.set_up()
	var bus := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	if on and _muffle == null:
		_muffle = AudioEffectLowPassFilter.new()
		_muffle.cutoff_hz = 520.0
		AudioServer.add_bus_effect(bus, _muffle)
	elif not on and _muffle != null:
		for i: int in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == _muffle:
				AudioServer.remove_bus_effect(bus, i)
		_muffle = null


func _exit_tree() -> void:
	_quiet_the_room(false)


## From the inside. They always answer.
func knock() -> void:
	if coffin.model.get("bell", false):
		sound("desk_bell", coffin.position + Vector3(0.3, 0.8, -0.8), -4.0, 0.8)
	else:
		sound("haunted_trade_knock", coffin.position + Vector3(0, 0.3, 0), -4.0, 0.9)
	_until = minf(_until, 1.8)


func _process(delta: float) -> void:
	_until -= delta
	if _until > 0.0:
		return
	_until = randf_range(13.0, 22.0)
	_knocks += 1
	sound("haunted_trade_knock", coffin.position + Vector3(0.3, 0.5, -0.6), 0.0, 1.05)
	if _knocks > 1 and _knocks % 3 == 0:
		return # Only a knock.
	await get_tree().create_timer(1.6).timeout
	if not _station.in_use():
		return
	if _voice == null:
		_voice = Voice.add_to(self, coffin.position + Vector3(0.6, 0.9, -0.4), 6.0)
	_voice.speak("haunted_trade/" + LINES[_next_line % LINES.size()])
	_next_line += 1


func capture() -> Variant:
	return _was_open if _station != null and _station.in_use() else is_open


func restore(state: Variant) -> void:
	swing(bool(state), false)
