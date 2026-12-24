extends Prop
## A coin washer or dryer with a round door. Dryers are warm. One of them has
## somebody's load in it, finished.

@export var dries := false
@export var full := false
@export var running := false
@export var number := 1

const CYCLE := 48.0
const DRUM := Vector3(0, 0.62, 0.34)

var inside := false
var left := 0.0

var _drum: Node3D
var _cloth: Node3D
var _door: Node3D
var _door_open := false
var _hum: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _handle: Interactable
var _slot: Interactable


func _ready() -> void:
	remember()
	inside = full
	_drum = pivot(DRUM)
	var back := cylinder(0.2, 0.01, Vector3(0, 0, -0.10), "#50585a r0.35 m0.9", _drum)
	back.rotation.x = PI / 2.0
	for i: int in 3:
		box(Vector3(0.03, 0.09, 0.12), Vector3.UP.rotated(Vector3.BACK, i * TAU / 3.0) * 0.17, "#7c8688 r0.35 m0.9", _drum).rotation.z = i * TAU / 3.0
	_cloth = pivot(Vector3.ZERO, _drum)
	var paints: Array[String] = ["#dfe6e4 r0.95", "#1c8a88 r0.95", "#d8602c r0.95", "#e8e0cc r0.95", "#20383c r0.95"]
	for i: int in 5:
		ball(0.075, Vector3(0.09 * cos(i * 1.3), -0.07 + 0.05 * (i % 3), -0.04 + 0.02 * (i % 2)), paints[i], _cloth).scale = Vector3(1.0, 0.62, 0.7)
	_door = pivot(DRUM + Vector3(-0.24, 0, 0.03))
	var rim := TorusMesh.new()
	rim.inner_radius = 0.2
	rim.outer_radius = 0.245
	rim.rings = 32
	rim.ring_segments = 8
	rim.material = Blocks.material("chrome")
	part(rim, Vector3(0.24, 0, 0), _door).rotation.x = PI / 2.0
	var glass := cylinder(0.2, 0.01, Vector3(0.24, 0, 0), "#a8c8cc r0.04 a0.2", _door)
	glass.rotation.x = PI / 2.0
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_handle = handle("", Vector3(0.5, 0.5, 0.1), DRUM + Vector3(0, 0, 0.05), _use_door)
	_slot = handle("", Vector3(0.5, 0.18, 0.1), Vector3(0, 1.0, 0.33), _start)
	_lamp = ball(0.012, Vector3(0.2, 1.0, 0.335), "#ff7a30 g3")
	words(str(number), 0.07, Vector3(-0.2, 1.0, 0.332), Color(0.07, 0.36, 0.36), "round")
	_hum = loop("loop_reststop_dryer" if dries else "loop_reststop_washer", DRUM, -14.0, 11.0)
	if running:
		left = CYCLE * randf_range(0.5, 1.0) * 6.0
	_show()


func capture() -> Variant:
	return {"inside": inside, "left": left}


func restore(state: Variant) -> void:
	inside = bool(state.inside)
	left = float(state.left)
	_show()


func _start(_player: Player) -> void:
	if left > 0.0:
		Captions.say(self, "Eleven minutes. It has been eleven minutes for a while." if running else "Nearly done.")
		return
	if _door_open:
		_swing(false)
	if RestStop.of(self).pay(self):
		left = CYCLE
		_show()


func _use_door(player: Player) -> void:
	if left > 0.0:
		Captions.say(self, "Warm glass. You could stand here a while." if dries else "Somebody's things, going round.")
		return
	var held := Hands.carried(self)
	if not _door_open:
		_swing(true)
	elif inside:
		inside = false
		Hands.of(player).take(load_of_laundry())
		Captions.say(self, "Still warm. The name tapes say IVY.")
	elif held != null and held.id == &"reststop_laundry":
		Hands.of(player).discard()
		inside = true
	else:
		_swing(false)
	_show()


static func load_of_laundry() -> Held:
	var made := Held.new(&"reststop_laundry", "Warm laundry", Vector3(0.4, 0.2, 0.3))
	made.pose = Transform3D(Basis.IDENTITY, Vector3(0.02, -0.42, -0.5))
	var paints: Array[String] = ["#dfe6e4 r0.95", "#1c8a88 r0.95", "#d8602c r0.95", "#e8e0cc r0.95"]
	for i: int in 4:
		var lump := Blocks.add_mesh(made, "Lump", Shapes.sphere(Vector3(0.24, 0.12, 0.2), Blocks.material(paints[i]), 12), Vector3(0.07 * (i % 2 * 2 - 1), 0.06 + 0.035 * i, 0.03 * (i - 1.5)))
		lump.rotation.y = i * 0.8
	return made


func _swing(now: bool) -> void:
	_door_open = now
	sound("reststop_toggle", DRUM, -8.0, 0.7)
	create_tween().tween_property(_door, "rotation:y", -1.9 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)


func _show() -> void:
	_cloth.visible = inside or running
	_lamp.visible = left > 0.0
	_slot.prompt = "%s %d" % ["Dryer" if dries else "Washer", number] if left > 0.0 else "Put in a quarter"
	if left > 0.0:
		_handle.prompt = "Lean on the glass" if dries else "Watch it go round"
		if not _hum.playing:
			_hum.play(randf() * 2.0)
	else:
		_hum.stop()
		_handle.prompt = "Open the door" if not _door_open else ("Take the laundry" if inside else ("Put the laundry in" if Hands.has(self, "reststop_laundry") else "Close the door"))


func _process(delta: float) -> void:
	if left > 0.0:
		_drum.rotation.z -= delta * (4.4 if dries else 3.1)
		left -= delta
		if left <= 0.0:
			if running: # Somebody's. It never quite ends.
				left = CYCLE * 6.0
				return
			left = 0.0
			sound("reststop_buzzer", DRUM, -10.0)
			_show()
	elif _door_open:
		_show()
