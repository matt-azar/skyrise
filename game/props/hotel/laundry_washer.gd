extends Prop
## A big front-loading washer. Put a sheet in, start it, and take it out clean.

const WASHES_FOR := 14.0
const DRUM := Vector3(0, 0.86, 0.33)

@export var running := false
@export var number := 1

## "", "sheet" or "washed".
var inside := ""

var _left := 0.0
var _drum: Node3D
var _cloth: Node3D
var _door: Node3D
var _handle: Interactable
var _knob: Interactable
var _light: MeshInstance3D
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_drum = pivot(DRUM)
	var back := cylinder(0.27, 0.01, Vector3(0, 0, -0.02), "#6c7074 r0.35 m0.9", _drum)
	back.rotation.x = PI / 2.0
	for i: int in 18:
		var out := 0.09 if i < 6 else 0.19
		var hole := cylinder(0.011, 0.012, Vector3(cos(i * TAU / (6.0 if i < 6 else 12.0)) * out, sin(i * TAU / (6.0 if i < 6 else 12.0)) * out, -0.0185), "#141618 r0.6", _drum)
		hole.rotation.x = PI / 2.0
	for i: int in 3:
		var fin := box(Vector3(0.05, 0.1, 0.03), Vector3.UP.rotated(Vector3.BACK, i * TAU / 3.0) * 0.23, "#7c8084 r0.35 m0.9", _drum)
		fin.rotation.z = i * TAU / 3.0
	_cloth = pivot(Vector3(0, -0.12, 0.03), _drum)
	for i: int in 5:
		ball(0.06 + 0.02 * (i % 3), Vector3(0.075 * (i - 2), 0.02 * (i % 2), 0.0), "#ece5d6 r0.95", _cloth).scale = Vector3(1.1, 0.8, 0.45)
	_door = pivot(DRUM + Vector3(-0.32, 0, 0.09))
	var rim := part(_ring(0.27, 0.035), Vector3(0.32, 0, 0), _door)
	rim.rotation.x = PI / 2.0
	var glass := cylinder(0.262, 0.012, Vector3(0.32, 0, 0.004), "#a8c4cc r0.04 a0.22", _door)
	glass.rotation.x = PI / 2.0
	rounded(Vector3(0.035, 0.15, 0.03), 0.01, Vector3(0.6, 0, 0.035), "hotel_brass", _door)
	_handle = handle("", Vector3(0.62, 0.62, 0.12), DRUM + Vector3(0, 0, 0.12), _use)
	var dial := cylinder(0.045, 0.03, Vector3(0.3, 1.36, 0.42), "hotel_brass")
	dial.rotation.x = PI / 2.0
	_light = ball(0.016, Vector3(0.16, 1.36, 0.41), "#ffb040 g3")
	_knob = handle("", Vector3(0.14, 0.14, 0.09), Vector3(0.3, 1.36, 0.43), func(_player: Player) -> void: start(not running))
	words("No. %d" % number, 0.06, Vector3(-0.27, 1.36, 0.402), Color("d8b060"), "deco")
	_hum = loop("loop_hotel_washer", DRUM, -12.0, 12.0)
	_left = WASHES_FOR
	inside = "sheet" if running else ""
	Blocks.light_from_probes(self)
	HotelFood.rest_when_far(self)
	start(running, true)


static func _ring(radius: float, thick: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius
	mesh.outer_radius = radius + thick
	mesh.rings = 40
	mesh.ring_segments = 10
	mesh.material = Blocks.material("chrome")
	return mesh


func capture() -> Variant:
	return {"running": running, "inside": inside}


func restore(state: Variant) -> void:
	inside = (state as Dictionary).inside
	start(bool((state as Dictionary).running), true)


func start(now: bool, quietly := false) -> void:
	running = now
	if now:
		_left = WASHES_FOR
	if not quietly:
		sound("breaker", Vector3(0.3, 1.36, 0.4), -12.0)
	_show()


func _show() -> void:
	_light.visible = running
	_cloth.visible = not inside.is_empty()
	_knob.prompt = "Stop the washer" if running else "Start the washer"
	if running != _hum.playing:
		_hum.playing = running
	_handle.prompt = "Washing" if running else "Load the washer" if inside.is_empty() else "Take the clean sheet" if inside == "washed" else "Loaded. Turn the dial"


func _use(player: Player) -> void:
	if running:
		Captions.say(self, ["Round and round.", "One sheet, and what looks like a sleeve.", "The sleeve is waving."].pick_random())
		return
	var hands := Hands.of(player)
	if inside.is_empty() and Hands.has(self, "sheet"):
		hands.discard()
		inside = "sheet"
		Captions.say(self, "In it goes. Turn the dial.")
	elif not inside.is_empty() and hands.item == null:
		var clean := inside == "washed"
		var sheet := HotelSupply.make("sheet")
		if clean:
			sheet.id = &"washed"
			sheet.title = "Clean sheet, damp"
		hands.take(sheet)
		inside = ""
		if clean:
			Captions.say(self, "Clean and damp. The mangle will see to it.")
	elif inside.is_empty():
		Captions.say(self, "Empty. There are sheets in the hamper.")
	_swing()
	_show()


func _swing() -> void:
	sound("hotel_hatch", DRUM, -12.0, 1.2)
	var swing := create_tween()
	swing.tween_property(_door, "rotation:y", -1.7, 0.3).set_trans(Tween.TRANS_SINE)
	swing.tween_interval(0.6)
	swing.tween_property(_door, "rotation:y", 0.0, 0.35).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if not running:
		return
	_drum.rotation.z -= delta * 4.2
	_left -= delta
	if _left <= 0.0 and inside == "sheet":
		inside = "washed"
		sound("order_bell", Vector3(0, 1.4, 0.4), -12.0, 0.8)
		start(false, true)
