class_name LullAlleyTransformer
extends Prop
## The box that feeds the sign. Eight circuits, eight fuses, a test lamp on a wire and a switch.
## A post that doesn't light the lamp has a bad fuse. A post that does, under a dark letter, has
## a bad tube. The current has to be off to change either.

const NAMES: Array[String] = ["T", "H", "E", "L", "U", "L", "L", "Moon"]
const ROW := 1.34
const HINT := "[A] [D]  Move the test lamp      [Space]  Test      [R]  Change the fuse      [M]  Main switch"

var at := 3

var _station: PropStation
var _door: Node3D
var _knife: Node3D
var _probe: Node3D
var _bulb: MeshInstance3D
var _fuses: Array[MeshInstance3D] = []
var _busy := false


func _ready() -> void:
	_door = pivot(Vector3(0.3, 1.39, 0.17))
	var sheet := "#3a4442 r0.55 m0.4"
	rounded(Vector3(0.6, 0.78, 0.018), 0.005, Vector3(-0.3, 0, 0.012), sheet, _door)
	rounded(Vector3(0.05, 0.09, 0.02), 0.006, Vector3(-0.55, 0, 0.03), "#b8924e r0.32 m0.9", _door)
	box(Vector3(0.34, 0.1, 0.002), Vector3(-0.3, 0.2, 0.022), "#c8452f r0.5", _door)
	words("DANGER  9000 VOLTS", 0.03, Vector3(-0.3, 0.2, 0.0245), Color("f0e4c8"), "sign", _door)
	var inside := pivot(Vector3(-0.3, 0, 0), _door)
	inside.rotation.y = PI
	box(Vector3(0.46, 0.5, 0.002), Vector3(0, 0, 0.001), "#e4d8b8 r0.8", inside)
	words("DARK LETTER?\nTouch the lamp to its post.\nLamp dark: the fuse.\nLamp lit: the tube.\nMain switch OFF before you\nput a hand in here. - Otis", 0.03, Vector3(0, 0.02, 0.0035), Color("2a3560"), "hand", inside)
	for i: int in 8:
		var x := _x(i)
		cylinder(0.014, 0.03, Vector3(x, ROW, 0.185), "#e9e2d0 r0.25").rotation.x = PI / 2.0
		ball(0.008, Vector3(x, ROW, 0.206), "#b8924e r0.3 m0.9")
		for up: float in [0.045, 0.115]:
			box(Vector3(0.016, 0.012, 0.014), Vector3(x, ROW + up, 0.183), "#c77a55 r0.3 m0.9")
		var fuse := cylinder(0.0075, 0.07, Vector3(x, ROW + 0.08, 0.19), "#d8d2be r0.15")
		_fuses.append(fuse)
		words(NAMES[i] if i < 7 else "☾", 0.024, Vector3(x, ROW - 0.045, 0.1755), Color("2a2622"), "sign")
	words("OFF", 0.018, Vector3(-0.1, 1.655, 0.1755), Color("2a2622"), "sign")
	words("ON", 0.018, Vector3(0.1, 1.655, 0.1755), Color("2a2622"), "sign")
	rounded(Vector3(0.16, 0.05, 0.02), 0.004, Vector3(0, 1.6, 0.178), "#1c1a18 r0.35")
	_knife = pivot(Vector3(0, 1.6, 0.19))
	box(Vector3(0.012, 0.075, 0.01), Vector3(0, 0.035, 0.006), "#c77a55 r0.3 m0.9", _knife)
	rounded(Vector3(0.022, 0.035, 0.022), 0.008, Vector3(0, 0.082, 0.006), "#8e2f24 r0.35", _knife)
	_probe = pivot(Vector3(_x(at), ROW - 0.09, 0.24))
	var stem := cylinder(0.006, 0.07, Vector3(0, 0.03, -0.012), "#17161a r0.4", _probe)
	stem.rotation.x = -0.35
	_bulb = ball(0.014, Vector3(0, -0.012, 0.004), "#4a4640 r0.15", _probe)
	tube([Vector3(0, -0.02, 0.004), Vector3(0.02, -0.12, 0.0), Vector3(-0.03, -0.17, -0.03)], 0.003, "#17161a r0.6", _probe)
	_station = station("Open the transformer box", HINT, Vector3(0.6, 0.8, 0.12), Vector3(0, 1.39, 0.2), Vector3(0, 1.5, 0.78), Vector3(0, 1.43, 0.15))
	_station.field_of_view = 52.0
	_station.began.connect(func() -> void:
		sound("greenhouse_lid", Vector3(0.3, 1.4, 0.2), -8.0)
		_swing(-2.05))
	_station.finished.connect(func() -> void:
		sound("greenhouse_lid", Vector3(0.3, 1.4, 0.2), -10.0, 0.9)
		_swing(0.0))
	_station.pressed.connect(_on_pressed)
	FloorManager.when_complete(_show)


func _x(i: int) -> float:
	return -0.21 + 0.06 * i


func _swing(angle: float) -> void:
	create_tween().tween_property(_door, ^"rotation:y", -angle, 0.45).set_trans(Tween.TRANS_SINE)


func _show() -> void:
	var sign_ := LullAlleySign.of(self)
	if sign_ == null:
		return
	_fuses[LullAlleySign.BAD].material_override = Blocks.material("#d8d2be r0.15" if sign_.fuse_good else "#6b5a48 r0.2")
	_knife.rotation.z = -0.9 if sign_.main else 0.9


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		_move(-1)
	elif event.is_action_pressed(&"right"):
		_move(1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		test()
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode == KEY_R:
			change_fuse()
		elif key.keycode == KEY_M:
			throw_main()


func _move(way: int) -> void:
	at = clampi(at + way, 0, NAMES.size() - 1)
	sound("click", _probe.position, -20.0, 1.4)
	create_tween().tween_property(_probe, ^"position:x", _x(at), 0.12)


func test() -> void:
	if _busy:
		return
	_busy = true
	var sign_ := LullAlleySign.of(self)
	var live := sign_ != null and sign_.is_live(at)
	var touch := create_tween()
	touch.tween_property(_probe, ^"position", Vector3(_x(at), ROW - 0.068, 0.222), 0.1)
	touch.tween_callback(func() -> void:
		sound("jazz_alley_tap", _probe.position, -8.0)
		if live:
			_bulb.material_override = Blocks.material("#ffb060 g4"))
	touch.tween_interval(0.7)
	touch.tween_callback(func() -> void: _bulb.material_override = null)
	touch.tween_property(_probe, ^"position", Vector3(_x(at), ROW - 0.09, 0.24), 0.1)
	touch.tween_callback(func() -> void: _busy = false)
	if sign_ == null or not sign_.main:
		Captions.say(self, "Nothing anywhere. The main switch is off.")
	elif not live:
		Captions.say(self, "The lamp stays dark. No current gets this far.")
	elif not sign_.is_lit(at):
		Captions.say(self, "The lamp lights. There is current, and still no letter.")
	else:
		Captions.say(self, "The lamp lights. This one is fine.")


func change_fuse() -> void:
	var sign_ := LullAlleySign.of(self)
	if sign_ == null or _busy:
		return
	if sign_.main:
		sound("jazz_alley_bite", Vector3(_x(at), ROW, 0.2), -8.0)
		Captions.say(self, "It bites. The main switch goes off first.")
		return
	_busy = true
	var was_bad := at == LullAlleySign.BAD and not sign_.fuse_good
	var fuse := _fuses[at]
	var swap := create_tween()
	swap.tween_callback(func() -> void: sound("haunted_lab_switch", fuse.position, -12.0, 1.5))
	swap.tween_property(fuse, ^"position:z", 0.3, 0.2)
	swap.tween_callback(func() -> void:
		fuse.visible = false)
	swap.tween_interval(0.25)
	swap.tween_callback(func() -> void:
		if was_bad:
			sign_.fuse_good = true
		_show()
		fuse.visible = true)
	swap.tween_property(fuse, ^"position:z", 0.19, 0.2)
	swap.tween_callback(func() -> void:
		sound("click", fuse.position, -10.0)
		_busy = false)
	Captions.say(self, "The old one is black inside. A fresh one snaps in." if was_bad else "A good fuse for a good fuse.")


func throw_main() -> void:
	var sign_ := LullAlleySign.of(self)
	if sign_ == null:
		return
	sign_.main = not sign_.main
	sound("greenhouse_knife_switch", _knife.position, -5.0)
	_show()
	sign_.refresh()
	if not sign_.main:
		return
	if sign_.is_whole():
		Captions.say(self, "THE LULL. All of it.")
	elif sign_.is_live(LullAlleySign.BAD):
		Captions.say(self, "The last L tries, and dies. The glass must be cracked.", 5.0)
