extends Prop
## A string of lights on the bench, with one loose bulb. Find it, and every
## light in the grotto comes on.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const BULBS := 10
const COLORS: Array[String] = ["#ff4a3a", "#ffc040", "#48d868", "#4a96ff", "#ff7ac0"]

var plugged := false
var fixed := false
var loose := 6

var _plug: Node3D
var _plug_handle: Interactable
var _bulbs: Array[MeshInstance3D] = []
var _bulb_handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	loose = randi_range(1, BULBS - 2)
	var wire: Array[Vector3] = [Vector3(-0.86, 0.01, -0.12)]
	for i: int in BULBS:
		var at := _spot(i)
		wire.append(at + Vector3(-0.04, 0.008, 0))
		wire.append(at + Vector3(0.03, 0.008, 0.012))
	wire.append(Vector3(0.84, 0.01, 0.1))
	tube(wire, 0.0045, "#1c4a30 r0.7")
	for i: int in BULBS:
		var at := _spot(i)
		cylinder(0.011, 0.03, at + Vector3(0, 0.015, 0), "#1c4a30 r0.6")
		_bulbs.append(part(null, at + Vector3(0, 0.05, 0)))
		_bulb_handles.append(handle("Tighten the bulb", Vector3(0.1, 0.13, 0.12), at + Vector3(0, 0.05, 0), func(_player: Player) -> void: _twist(i)))
	_plug = pivot(Vector3(-0.92, 0.02, -0.12))
	var join := Kit.Join.new()
	join.rounded(Vector3(0.05, 0.026, 0.034), 0.006, Vector3.ZERO, "#1c4a30 r0.6")
	for side: float in [-1.0, 1.0]:
		join.box(Vector3(0.022, 0.012, 0.003), Vector3(-0.034, 0, side * 0.008), "brass")
	part(join.done(), Vector3.ZERO, _plug)
	var socket := Kit.Join.new()
	socket.rounded(Vector3(0.09, 0.05, 0.16), 0.01, Vector3(-1.05, 0.025, -0.12), "#f0ece0 r0.4")
	for z: float in [-0.16, -0.08]:
		socket.box(Vector3(0.004, 0.016, 0.004), Vector3(-1.004, 0.028, z), "#1d1f24")
	part(socket.done(), Vector3.ZERO)
	_plug_handle = handle("", Vector3(0.24, 0.12, 0.2), Vector3(-0.98, 0.04, -0.12), func(_player: Player) -> void: _push_plug())
	_show_lights(true)


func capture() -> Variant:
	return {"plugged": plugged, "fixed": fixed}


func restore(state: Variant) -> void:
	plugged = bool(state.get("plugged", false))
	fixed = bool(state.get("fixed", false))
	_show_lights.call_deferred(true)


func lit() -> bool:
	return plugged and fixed


func _spot(i: int) -> Vector3:
	return Vector3(-0.72 + i * 0.165, 0, 0.09 * sin(i * 1.9))


func _push_plug() -> void:
	plugged = not plugged
	sound("click", Vector3(-1, 0, 0), -6.0)
	if plugged and not fixed:
		sound("mall_magic_fizzle", Vector3(-0.8, 0, 0), -12.0)
		Captions.say(self, "The lights are off. One of the bulbs is loose.")
	_show_lights()


func _twist(i: int) -> void:
	var tween := create_tween()
	tween.tween_property(_bulbs[i], "rotation:y", _bulbs[i].rotation.y + 1.2, 0.25)
	sound("mall_magic_card", _spot(i), -8.0, 1.7)
	if fixed:
		return
	if i == loose:
		fixed = true
		if plugged:
			_show_lights()
		else:
			Captions.say(self, "That bulb was loose. Now plug in the lights.")
	elif plugged: # A flicker says how near it is.
		var away := absi(i - loose)
		Captions.say(self, "This one is tight, but it flickers. The loose one is next to it." if away == 1 else ("This one is tight, but it flickers a little." if away < 4 else "This one is tight."))
		if away < 4:
			sound("mall_magic_fizzle", _spot(i), -20.0 + (3 - away) * 3.0, 1.4)
			_paint(i, 1.6)
			await get_tree().create_timer(0.18, false).timeout
			_paint(i, 0.9 if lit() else 0.0)


func _paint(i: int, glow: float) -> void:
	var tint := COLORS[i % COLORS.size()]
	_bulbs[i].mesh = Shapes.sphere(Vector3(0.026, 0.048, 0.026), Blocks.material("%s r0.15 g%.1f" % [tint, glow] if glow > 0.0 else Color(tint).darkened(0.45).to_html(false).insert(0, "#") + " r0.15"), 10)


func _show_lights(instant := false) -> void:
	_plug_handle.prompt = "Unplug the lights" if plugged else "Plug in the lights"
	_plug.position.x = -0.985 if plugged else -0.9
	for i: int in BULBS:
		_paint(i, 0.9 if lit() else 0.0)
	get_tree().call_group(Kit.FESTIVE, &"set_lit", lit())
	if lit() and not instant:
		sound("mall_magic_bulbs", Vector3(0, 0.5, 0), -4.0)
		Captions.say(self, "There.")
		Facts.put("mall.grotto_lit")
