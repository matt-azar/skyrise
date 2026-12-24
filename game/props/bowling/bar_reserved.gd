extends Prop
## The reserved place at the end of the bar: a coaster, a small card and a tip jar.
## A drink off the house list can be set down here.

const PLACE := Vector3(0.0, 0.0045, 0.03)
const JAR := Vector3(-0.17, 0, -0.06)

## The drink standing there.
var served := ""

var _glass: BarGlass
var _handle: Interactable


func _ready() -> void:
	remember()
	cylinder(0.047, 0.004, PLACE + Vector3(0, -0.0025, 0), "#efe2c6 r0.85")
	lathe([Vector2(0.039, 0.0024), Vector2(0.0375, 0.003), Vector2(0.036, 0.0024)], PLACE + Vector3(0, -0.0025, 0), "#a8322a r0.8")
	var tent := pivot(Vector3(0.115, 0.0, -0.06))
	tent.rotation.y = -0.25
	for side: float in [-1.0, 1.0]:
		var leaf := box(Vector3(0.088, 0.054, 0.0012), Vector3(0, 0.0245, side * 0.0135), "#efe2c6 r0.8", tent)
		leaf.rotation.x = side * -0.45
		var line := words("RESERVED", 0.016, Vector3(0, 0.0255, side * 0.0149), Color("7a2220"), "bold", tent)
		line.rotation = Vector3(-0.45 * side, 0.0 if side > 0.0 else PI, 0) if side > 0.0 else Vector3(-0.45, PI, 0)
	var jar := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.045, 0.004), Vector2(0.045, 0.095), Vector2(0.038, 0.108), Vector2(0.041, 0.118), Vector2(0.0395, 0.118), Vector2(0.036, 0.108), Vector2(0.043, 0.094), Vector2(0.043, 0.006), Vector2(0, 0.005)]), null, 28), JAR)
	jar.material_override = BarGlass.clear_glass()
	words("TIPS", 0.022, JAR + Vector3(0, 0.055, 0.0465), Color("f3e6c8"), "hand")
	for i: int in 2:
		var coin := cylinder(0.0115, 0.002, JAR + Vector3(cos(i * 2.4) * 0.026, 0.0075 + 0.0008 * i, sin(i * 2.4) * 0.026), "#c9ccd0 r0.28 m1" if i > 0 else "#b8743c r0.3 m1")
		coin.rotation = Vector3(0.15 * sin(i * 1.7), 0, 0.15 * cos(i * 2.9))
	_handle = handle("", Vector3(0.17, 0.17, 0.15), PLACE + Vector3(0, 0.08, 0), _use)
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.timeout.connect(_show_prompt) # What the player carries may have changed.
	add_child(clock)
	clock.start()
	_show_prompt()


func capture() -> Variant:
	return {"served": served, "glass": _glass.capture() if _glass != null else {}}


func restore(state: Variant) -> void:
	served = String(state.served)
	if not (state.glass as Dictionary).is_empty():
		_set_glass(BarGlass.from_state(state.glass))
	_show_prompt()


func _use(player: Player) -> void:
	if not served.is_empty():
		sound("bowling_bar_clink", PLACE, -12.0, 0.8)
		_set_glass(null)
		served = ""
		_show_prompt()
		return
	var item := Hands.of(player).item
	if item != null and String(item.id).begins_with("drink:") and String(item.id).length() > 6:
		served = String(item.id).trim_prefix("drink:")
		var glass := item.data.glass as BarGlass
		Hands.of(player).give()
		item.remove_child(glass)
		glass.transform = Transform3D.IDENTITY
		item.queue_free()
		_set_glass(glass)
		sound("bowling_bar_set", PLACE, -10.0)
		_show_prompt()
	else:
		Captions.say(self, "This seat is reserved.")


func _set_glass(glass: BarGlass) -> void:
	if _glass != null:
		_glass.queue_free()
	_glass = glass
	if glass != null:
		glass.position = PLACE
		add_child(glass)


func _show_prompt() -> void:
	var item := Hands.carried(self)
	if not served.is_empty():
		_handle.prompt = "Clear the glass"
	elif item != null and String(item.id).begins_with("drink:"):
		_handle.prompt = "Serve it here"
	else:
		_handle.prompt = "Look at the card"
