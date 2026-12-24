extends "res://game/props/hinged.gd"
## The microwave. It takes whatever is carried and gives it back hot. It stops
## at once if there is metal inside.

const PLATE := Vector3(-0.05, 0.05, 0.0)
const SECONDS := 7.0

var inside: Held
var running := false

var _left := 0.0
var _plate: Node3D
var _spot: Interactable
var _start: Interactable
var _hum: AudioStreamPlayer3D
var _screen: Label3D


func _ready() -> void:
	door = Vector3(0.36, 0.25, 0.02)
	at = Vector3(-0.06, 0.15, 0.18)
	material = "#1b1e20 r0.2"
	title = "the microwave"
	super()
	_plate = pivot(PLATE)
	cylinder(0.13, 0.006, Vector3.ZERO, "#d8e6ea r0.06 a0.5", _plate)
	_spot = handle("", Vector3(0.3, 0.18, 0.26), PLATE + Vector3(0, 0.09, 0), _use_plate)
	_spot.name = "Plate"
	_start = handle("Start", Vector3(0.09, 0.09, 0.03), Vector3(0.18, 0.09, 0.185), func(_player: Player) -> void: start())
	_start.name = "Start"
	_screen = words("0:00", 0.034, Vector3(0.18, 0.215, 0.182), Color("7fe0a0"), "terminal")
	_hum = loop("loop_microwave", PLATE, -10.0, 10.0)
	_describe()


func start() -> void:
	if running:
		return
	if is_open:
		_swing(false)
	running = true
	_left = SECONDS
	sound("beep", _start.position, -12.0)
	_hum.play()
	if SecurityThings.is_metal(inside):
		sound("crack", PLATE, -4.0, 1.3)
		Captions.say(self, "Metal can't go in the microwave.")
		_left = 0.6
	_describe()


func _use_plate(player: Player) -> void:
	var hands := Hands.of(player)
	if inside != null:
		var out := inside
		inside = null
		_plate.remove_child(out)
		hands.take(out)
	elif hands.item != null and hands.item.size.x < 0.3 and hands.item.size.y < 0.22:
		inside = hands.give()
		_plate.add_child(inside)
		inside.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.004, 0))
		Blocks.light_from_probes(inside)
	sound("clink", PLATE, -14.0, 0.8)
	_describe()


func _process(delta: float) -> void:
	_describe()
	if not running:
		return
	if is_open:
		_stop()
		return
	_left -= delta
	_plate.rotate_y(delta * 1.2)
	if _left <= 0.0:
		_stop()
		sound("order_bell", _start.position, -8.0, 1.2)
		if inside != null and not SecurityThings.is_metal(inside) and not inside.data.get("hot", false):
			inside.data["hot"] = true
			inside.title = "Hot " + inside.title.to_lower()


func _stop() -> void:
	running = false
	_hum.stop()
	_describe()


func _swing(now: bool, instant := false) -> void:
	super(now, instant)
	if _spot != null:
		_describe()


func _describe() -> void:
	_screen.text = "0:%02d" % ceili(_left * 5.0) if running else "0:00"
	var held := Hands.carried(self) if is_inside_tree() else null
	_spot.enabled = is_open and (inside != null or held != null)
	_spot.collision_layer = Interactable.LAYER if _spot.enabled else 0
	if _spot.enabled:
		_spot.prompt = "Take the " + inside.title.to_lower() if inside != null else "Put in the " + held.title.to_lower()
	_start.prompt = "Wait for the microwave" if running else "Start"
