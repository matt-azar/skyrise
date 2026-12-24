extends Prop
## The label punch. Type, and the letters come out white on a red strip. Enter
## sticks the strip on the tape in the player's hand, or on the bench.

const LONGEST := 14
const MOUTH := Vector3(-0.3, 0.872, 0.0)
const HINT := "Type.     [Enter]  %s     [Backspace]  Delete a letter"

var strip := ""
var stuck: Array[String] = []

var _station: PropStation
var _wheel: Node3D
var _tail: Node3D
var _letters: Label3D
var _bench: Array[Node3D] = []


func _ready() -> void:
	remember()
	_wheel = pivot(MOUTH)
	cylinder(0.085, 0.022, Vector3.ZERO, "#e8e2cc r0.35", _wheel)
	cylinder(0.03, 0.03, Vector3(0, 0.004, 0), "#e0a040 r0.4", _wheel)
	for i: int in 26:
		var turn := TAU * i / 26.0
		var letter := words(char(65 + i), 0.013, Vector3(sin(turn), 0, cos(turn)) * 0.07 + Vector3(0, 0.0125, 0), Color("26241f"), "sign", _wheel)
		letter.rotation = Vector3(-PI / 2.0, turn, 0)
	_tail = pivot(Vector3(-0.17, 0.835, 0.06))
	box(Vector3(1, 0.0015, 0.024), Vector3(0.5, 0, 0), "#7a2a22 r0.35", _tail)
	_letters = words("", 0.019, Vector3(-0.165, 0.8375, 0.06), Color("f4efe2"), "terminal")
	_letters.rotation.x = -PI / 2.0
	_letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_station = station("Punch a label", "", Vector3(0.6, 0.22, 0.5), Vector3(-0.22, 0.9, 0.04), Vector3(-0.17, 1.24, 0.34), Vector3(-0.17, 0.84, 0.02))
	_station.began.connect(_tell)
	_station.pressed.connect(_on_key)
	_show()


func _tell() -> void:
	var tape := SecurityTapes.id_of(Hands.carried(self))
	_station.say_hint(HINT % ("Stick it on the bench" if tape.is_empty() else "Stick it on the tape"))


func _on_key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		stick(_station.player)
	elif key.physical_keycode == KEY_BACKSPACE:
		strip = strip.left(-1)
		sound("click", MOUTH, -14.0)
		_show()
	elif key.unicode >= 32 and not key.ctrl_pressed and not key.alt_pressed and not key.meta_pressed:
		punch(char(key.unicode))


func punch(letter: String) -> void:
	if strip.length() >= LONGEST:
		_station.say_hint("The strip is full.     [Enter]  Tear it off")
		return
	strip += letter.to_upper()
	sound("security_tapes_punch", MOUTH, -8.0, randf_range(0.95, 1.05))
	var code := letter.to_upper().unicode_at(0) - 65
	create_tween().tween_property(_wheel, "rotation:y", -TAU * code / 26.0, 0.07)
	_show()


func stick(player: Player) -> void:
	if strip.strip_edges().is_empty():
		return
	var tape := Hands.of(player).item if player != null else null
	sound("security_tapes_snip", MOUTH, -8.0, 1.2)
	if not SecurityTapes.id_of(tape).is_empty():
		SecurityTapes.relabel(self, tape, strip)
		_station.leave()
		Captions.say(self, "The label is on the tape.")
	else:
		stuck.append(strip)
		if stuck.size() > 4:
			stuck.pop_front()
	strip = ""
	_show()


func _show() -> void:
	_letters.text = strip
	_tail.scale.x = 0.03 + strip.length() * 0.0117
	for old: Node3D in _bench:
		old.queue_free()
	_bench.clear()
	for i: int in stuck.size():
		var made := pivot(Vector3(0.12 + (i % 2) * 0.03, 0.802, 0.14 + i * 0.04))
		made.position = Vector3(-0.05 + (i % 2) * 0.05, 0.802, 0.2 + i * 0.032)
		box(Vector3(0.02 + stuck[i].length() * 0.0117, 0.0015, 0.024), Vector3.ZERO, ["#7a2a22 r0.35", "#22302d r0.35"][i % 2], made)
		words(stuck[i], 0.019, Vector3(0, 0.0016, 0), Color("f4efe2"), "terminal", made).rotation.x = -PI / 2.0
		made.rotation.y = 0.05 * (i % 3 - 1)
		_bench.append(made)


func capture() -> Dictionary:
	return {"strip": strip, "stuck": stuck.duplicate()}


func restore(state: Dictionary) -> void:
	strip = String(state.get("strip", ""))
	stuck.assign(state.get("stuck", []))
	_show()
