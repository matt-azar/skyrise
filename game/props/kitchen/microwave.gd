extends KitchenProp
## Heats whatever fits. Each press of the big button adds 20 seconds. Too long
## and it boils over, and metal makes sparks.

const TURN := 1.1
const HOT_AFTER := 10.0
const TOO_LONG := 45.0
const ADDS := 20
const MOST := 60
const PLATE := Vector3(-0.065, 0.045, 0.0)

var inside: Held
var left := 0.0
var running := false

var _cooked := 0.0
var _door: Leaf
var _plate: Node3D
var _spot: Interactable
var _screen: Label3D
var _start: Interactable
var _lamp: OmniLight3D
var _hum: AudioStreamPlayer3D
var _sparks: CPUParticles3D
var _spark_in := 0.0


func _ready() -> void:
	remember()
	watch(3.0, Vector3.ZERO)
	_door = leaf("door", "microwave", "left", Vector3(0.345, 0.262, 0.022), Vector3(-0.072, 0.145, 0.176), "", Vector2.ZERO)
	_door.opened = _on_door
	var frame := Kitchen.model("microwave_door", func(root: Node3D) -> void:
		for side: float in [-1.0, 1.0]:
			Kitchen.box(root, Vector3(0.345, 0.045, 0.022), Vector3(0, side * 0.1085, 0), "#17191b r0.25")
			Kitchen.box(root, Vector3(0.05, 0.172, 0.022), Vector3(side * 0.1475, 0, 0), "#17191b r0.25")
		Kitchen.box(root, Vector3(0.245, 0.172, 0.006), Vector3.ZERO, "#0c0e10 r0.08 a0.62")
		Kitchen.pipe(root, [Vector3(0.15, -0.085, 0.011), Vector3(0.15, -0.085, 0.034), Vector3(0.15, 0.085, 0.034), Vector3(0.15, 0.085, 0.011)], 0.006, "chrome"))
	frame.position.x = 0.1725
	_door.move.add_child(frame)
	_plate = pivot(PLATE)
	cylinder(0.125, 0.006, Vector3(0, 0.0, 0), "#d8e6ea r0.06 a0.4", _plate)
	_spot = handle("", Vector3(0.28, 0.15, 0.24), PLATE + Vector3(0, 0.08, 0), _use_plate)
	_screen = words("12:00", 0.036, Vector3(0.182, 0.232, 0.1795), Color("ffae42"), "terminal")
	_start = handle("", Vector3(0.12, 0.07, 0.03), Vector3(0.182, 0.155, 0.18), func(_player: Player) -> void: press_start())
	handle("Stop", Vector3(0.12, 0.05, 0.03), Vector3(0.182, 0.075, 0.18), func(_player: Player) -> void: press_stop())
	_lamp = lamp(Vector3(-0.065, 0.2, 0.05), Color(1.0, 0.82, 0.52), 0.3, 0.36)
	_lamp.light_specular = 0.0
	_lamp.hide()
	_hum = loop("loop_microwave", Vector3(0, 0.15, 0), -9.0, 12.0)
	_sparks = CPUParticles3D.new()
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 0.9
	_sparks.amount = 14
	_sparks.lifetime = 0.35
	_sparks.initial_velocity_min = 0.3
	_sparks.initial_velocity_max = 0.8
	_sparks.spread = 180.0
	_sparks.gravity = Vector3(0, -2, 0)
	_sparks.mesh = Blocks.box_mesh(Vector3(0.003, 0.003, 0.012), "#fff0c0 g6")
	_sparks.position = PLATE + Vector3(0, 0.08, 0)
	add_child(_sparks)
	_describe()


func _busy() -> bool:
	return running


func can_heat(held: Held) -> bool:
	if held == null or held.size.x > 0.3 or held.size.y > 0.2:
		return false
	return held.has_method(&"heat")


func _use_plate(player: Player) -> void:
	if not _door.open:
		return
	var hands := Hands.of(player)
	if inside != null:
		var out := inside
		inside = null
		_cooked = 0.0
		_plate.remove_child(out)
		hands.take(out)
		sound("clink", PLATE, -14.0, 0.8)
	elif can_heat(hands.item):
		put_in(hands.give())
		sound("clink", PLATE, -12.0, 0.75)
	_describe()


func put_in(held: Held) -> void:
	inside = held
	_cooked = 0.0
	_plate.add_child(held)
	held.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.004, 0))
	if held.size.y > 0.16: # Too tall, so it lies down.
		held.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.004 + held.size.z / 2.0, held.size.y / 2.0))
	Blocks.light_from_probes(held)


func press_start() -> void:
	if _door.open:
		set_open("door", false)
	sound("beep", Vector3(0.18, 0.15, 0.18), -12.0, 1.0)
	left = minf(ceilf(left) + ADDS, MOST)
	running = true
	_hum.play()
	_lamp.show()
	wake()
	_describe()


func press_stop() -> void:
	sound("beep", Vector3(0.18, 0.08, 0.18), -12.0, 0.8)
	if not running:
		left = 0.0
	_halt()


func _halt() -> void:
	running = false
	_hum.stop()
	_lamp.visible = _door.open
	wake()
	_describe()


func _on_door(now: bool) -> void:
	if _lamp == null:
		return
	if now and running:
		_halt()
	_lamp.visible = now or running
	_describe()


func _process(delta: float) -> void:
	_describe()
	if not running:
		return
	left -= delta
	_plate.rotate_y(delta * TURN)
	if inside != null:
		_cook(delta)
	if left <= 0.0:
		left = 0.0
		_halt()
		_ding()


func _cook(delta: float) -> void:
	var before := _cooked
	_cooked += delta
	if inside is KitchenFood and (inside as KitchenFood).spec.get("metal", false):
		_spark_in -= delta
		if _spark_in <= 0.0:
			_spark_in = randf_range(0.25, 0.7)
			_sparks.restart()
			sound("crack", PLATE, -4.0, randf_range(1.0, 1.6))
		if _cooked > 4.0:
			left = 0.0
			_halt()
			_screen.text = "NO."
			Captions.say(self, "It has seen what you are doing, and it has stopped.")
			sound("wrong", PLATE, -10.0, 1.3)
			_cooked = 0.0
		return
	if before < HOT_AFTER and _cooked >= HOT_AFTER:
		inside.call(&"heat")
	if before < TOO_LONG and _cooked >= TOO_LONG:
		sound("splat", PLATE, -4.0, 0.9)
		Captions.say(self, "Something in there just gave up.")


func _ding() -> void:
	for i: int in 3:
		if not is_inside_tree():
			return
		sound("order_bell" if i == 0 else "beep", Vector3(0.18, 0.2, 0.18), -8.0 if i == 0 else -10.0, 1.25)
		await get_tree().create_timer(0.45, false).timeout


func _describe() -> void:
	if _screen == null:
		return
	if running or left > 0.0:
		var seconds := ceili(left)
		_screen.text = "%d:%02d" % [seconds / 60, seconds % 60]
	elif _screen.text != "NO.":
		_screen.text = "HOT" if inside != null and inside.data.get("hot", false) else "12:00" # Nobody ever set it.
	_start.prompt = "Add 20 seconds" if running else "Start"
	var held := Hands.carried(self) if is_inside_tree() else null
	_spot.enabled = _door.open and (inside != null or can_heat(held))
	if inside != null:
		_spot.prompt = "Take " + inside.title.to_lower()
	elif _spot.enabled:
		_spot.prompt = "Put in " + held.title.to_lower()


func capture() -> Variant:
	var state := capture_leaves()
	if inside != null:
		state["inside"] = Kitchen.pack(inside)
	return state


func restore(state: Variant) -> void:
	restore_leaves(state)
	if inside == null and state.has("inside"):
		var held := Kitchen.unpack(state.inside)
		if held != null:
			put_in(held)
	_describe()
