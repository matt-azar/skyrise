extends Prop
## The library ladder. Push it along its rail, or climb it to read the top shelf.
## One tape up there has no business being up there.

const REACH := 3.6 # How far it rolls either way.
const PRIZE := 2.55
const TAPE := "blank"

var along := -2.4

var _frame: Node3D
var _climb: PropStation
var _speaker: AudioStreamPlayer3D
var _tape: Node3D
var _found: Interactable
var _taken: Held


func _ready() -> void:
	remember()
	_frame = pivot(Vector3.ZERO)
	for x: float in [-0.22, 0.22]:
		tube([Vector3(x, 0.09, 0.62), Vector3(x, 2.72, 0.16)], 0.022, "#8a5a34 r0.45", _frame)
		tube([Vector3(x, 2.72, 0.16), Vector3(x, 2.86, 0.12), Vector3(x, 2.88, 0.03)], 0.012, "#b08a45 r0.3 m1", _frame)
		cylinder(0.055, 0.03, Vector3(x, 0.055, 0.63), "#121316 r0.6", _frame).rotation.z = PI / 2.0
	for i: int in 8:
		var part_up := (i + 1) / 9.0
		box(Vector3(0.44, 0.022, 0.085), Vector3(0, 0.09 + 2.63 * part_up, 0.62 - 0.46 * part_up), "#a87044 r0.5", _frame)
	handle("Push the ladder", Vector3(0.6, 1.0, 0.25), Vector3(0, 0.6, 0.6), _push, _frame)
	_climb = station("Climb the ladder", "[A] [D]  Roll along      [E]  Take what you see      [Esc]  Climb down",
			Vector3(0.6, 0.7, 0.25), Vector3(0, 1.5, 0.45), Vector3(0, 2.62, 0.78), Vector3(0, 2.62, 0.0))
	_climb.pressed.connect(_on_pressed)
	_speaker = loop("loop_tv_roll", Vector3(0, 0.1, 0.6), -10.0, 12.0)
	_tape = pivot(Vector3(PRIZE, 2.575, 0.12))
	TapeStock.case(_tape, TAPE)
	_place()


func capture() -> Variant:
	return along


func restore(state: Variant) -> void:
	along = float(state)
	_place()


func _place() -> void:
	along = clampf(along, -REACH, REACH)
	_frame.position.x = along
	_climb.position.x = along


func _push(player: Player) -> void:
	# It rolls away from whoever pushes it.
	var way := signf(along - to_local(player.global_position).x)
	if absf(along + way * 0.5) > REACH:
		way = -way
	var goal := clampf(along + way * 1.8, -REACH, REACH)
	_speaker.play()
	var tween := create_tween()
	tween.tween_method(func(x: float) -> void:
		along = x
		_place(), along, goal, 1.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_speaker.stop)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		if _tape.visible and absf(along - PRIZE) < 0.5:
			_taken = TapeStock.make(TAPE)
			Hands.of(_climb.player).take(_taken)
			_tape.hide()
			sound("tv_clunk", _tape.position, -8.0)
			Captions.say(self, "It was filed under nothing.")
		else:
			Captions.say(self, "Nothing loose here. Every spine is dusted.")


func _process(delta: float) -> void:
	_tape.visible = not is_instance_valid(_taken)
	for deck: Node in get_tree().get_nodes_in_group(TapeDeck.GROUP):
		if (deck as TapeDeck).tape == TAPE:
			_tape.hide()
	if not _climb.in_use():
		return
	var push := _climb.stick().x
	if absf(push) > 0.1:
		along += push * 1.1 * delta # It faces the shelf, so right is right.
		_place()
	if (absf(push) > 0.1) != _speaker.playing:
		if absf(push) > 0.1:
			_speaker.play()
		else:
			_speaker.stop()
