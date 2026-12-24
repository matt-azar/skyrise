class_name LullCellarCask
extends Prop
## A cask with a tap, and a cup on a chain. The spigot drips for a while afterward.

const TAP := Vector3(0, 0.62, 0.52)
const SAID: Array[String] = ["Port, or something that has been standing next to port.", "It is better at the second asking.", "Warm, dark, and in no hurry.", "The cask gives a small sigh. So do you."]

var cups := 0

var _tap: Node3D
var _cup: Node3D
var _wine: MeshInstance3D
var _full := false
var _handle: Interactable
var _stream: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	_tap = pivot(TAP + Vector3(0, 0.035, 0))
	var key := BowlingAssembly.new()
	key.cylinder(0.006, 0.05, Vector3(0, 0.012, 0), "#b8924e r0.3 m0.9", Vector3.ZERO, 10)
	key.rounded(Vector3(0.07, 0.014, 0.014), 0.005, Vector3(0, 0.038, 0), "#b8924e r0.3 m0.9")
	part(key.build(), Vector3.ZERO, _tap)
	_cup = pivot(TAP + Vector3(0, -0.24, 0.05))
	var cup := BowlingAssembly.new()
	cup.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.04, 0.03), Vector2(0.042, 0.075), Vector2(0.039, 0.075), Vector2(0.036, 0.03), Vector2(0, 0.008)], Vector3.ZERO, "#a9abad r0.22 m0.95", Vector3.ZERO, 20)
	part(cup.build(), Vector3.ZERO, _cup)
	_wine = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.038, 0), Vector2(0, 0.0004)]), Blocks.material("#4a0f1a r0.06"), 18), Vector3(0, 0.055, 0), _cup)
	_wine.hide()
	_stream = cylinder(0.004, 0.17, TAP + Vector3(0, -0.12, 0.05), "#5a1420 r0.05 a0.85")
	_stream.hide()
	_handle = handle("Fill the cup", Vector3(0.3, 0.46, 0.26), TAP + Vector3(0, -0.08, 0.04), func(_by: Player) -> void: _use())


func _use() -> void:
	if _busy:
		return
	if _full:
		_full = false
		_wine.hide()
		sound("bowling_bar_sip", TAP, -9.0)
		Captions.say(self, SAID[cups % SAID.size()])
		cups += 1
		_handle.prompt = "Fill the cup"
		return
	_busy = true
	sound("jazz_cellar_valve", TAP, -14.0, 1.3)
	sound("hotel_pour", TAP, -9.0, 0.9)
	var tween := create_tween()
	tween.tween_property(_tap, ^"rotation:y", PI / 2.0, 0.25)
	tween.tween_callback(_stream.show)
	tween.tween_interval(1.0)
	tween.tween_callback(func() -> void:
		_stream.hide()
		_wine.show())
	tween.tween_property(_tap, ^"rotation:y", 0.0, 0.25)
	await tween.finished
	_full = true
	_busy = false
	_handle.prompt = "Drink"


func capture() -> Variant:
	return cups


func restore(state: Variant) -> void:
	cups = int(state)
