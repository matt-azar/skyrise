class_name LibWallsNight
extends Prop
## Where the night desk sits: a table between the walls with a stamp, a slip to
## put it on, and a mug that is always hot.

const SLIP := Vector3(0.05, 0.7625, 0.05)
const SIPS: Array[String] = ["Tea. Still hot.", "Still hot. Nobody has come in.", "It is full again."]

var _stamp: Node3D
var _marks: Node3D
var _count := 0
var _sips := 0
var _busy := false


func _ready() -> void:
	remember()
	_marks = pivot(SLIP)
	box(Vector3(0.22, 0.001, 0.14), Vector3(0, 0, 0), "#d9c9a0 r0.95", _marks).name = "Slip"
	_stamp = pivot(Vector3(0.34, 0.793, 0.06))
	rounded(Vector3(0.07, 0.022, 0.034), 0.004, Vector3(0, 0.011, 0), "lib_oak_loose", _stamp)
	lathe([Vector2(0, 0), Vector2(0.01, 0), Vector2(0.009, 0.03), Vector2(0.018, 0.05), Vector2(0.014, 0.068), Vector2(0, 0.072)], Vector3(0, 0.02, 0), "lib_oak_dark_loose", _stamp)
	handle("Stamp a slip", Vector3(0.36, 0.14, 0.26), Vector3(0.16, 0.82, 0.05), func(_player: Player) -> void: stamp())
	handle("Drink from the mug", Vector3(0.13, 0.14, 0.12), Vector3(-0.12, 0.81, -0.14), func(_player: Player) -> void:
		sound("lib_walls_sip", Vector3(-0.12, 0.82, -0.14), -12.0)
		Captions.say(self, SIPS[_sips % SIPS.size()], 2.4)
		_sips += 1)
	var steam := Ironwork.puffs(self, Vector3(-0.12, 0.85, -0.14), 6, 2.6, 0.05, Color(1, 1, 1, 0.1))
	(steam.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.05, 0)
	(steam.process_material as ParticleProcessMaterial).initial_velocity_max = 0.03
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(func() -> void: steam.emitting = LibWallsKit.player_near(self, 4.0))
	add_child(clock)
	_draw()


func stamp() -> void:
	if _busy:
		return
	_busy = true
	var home := Vector3(0.34, 0.793, 0.06)
	var over := SLIP + Vector3(0.0, 0.06, 0.0)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_stamp, ^"position", over, 0.25)
	move.tween_property(_stamp, ^"position", SLIP, 0.08)
	move.tween_callback(func() -> void:
		sound("rubber_stamp", SLIP, -6.0, 0.9)
		_count = _count % 3 + 1
		_draw())
	move.tween_interval(0.12)
	move.tween_property(_stamp, ^"position", over, 0.12)
	move.tween_property(_stamp, ^"position", home, 0.28)
	move.tween_callback(func() -> void: _busy = false)


func _draw() -> void:
	for old: Node in _marks.get_children():
		if old is Label3D:
			old.queue_free()
	for i: int in mini(_count, 3): # A new slip once this one is full.
		var label := words("NIGHT DESK\n%s" % LibWallsKit.date().to_upper(), 0.016, Vector3(-0.03 + 0.03 * i, 0.0012 + 0.0002 * i, -0.04 + 0.04 * i), Color("7a2a22", 0.85), "typed", _marks)
		label.rotation = Vector3(-PI / 2.0, 0.05 - 0.09 * i, 0)
		label.line_spacing = -8


func capture() -> Variant:
	return _count


func restore(state: Variant) -> void:
	_count = int(state)
	_draw()
