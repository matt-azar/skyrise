extends RadioFoley
## A pitcher and a glass. The microphone cannot tell water from tea.

const FULL := 3
const GLASS := "#dfeeee r0.05 a0.28"
const WATER := "#9cc4c4 r0.05 a0.6"

var poured := 0

var _pitcher: Node3D
var _inside: Node3D
var _water: Node3D
var _stream: Node3D
var _handle: Interactable
var _drink: Interactable
var _busy := false


func effects() -> PackedStringArray:
	return ["glass:pour"]


func _ready() -> void:
	_pitcher = pivot(Vector3(-0.1, 0.012, 0))
	var jug: Array[Vector2] = [Vector2(0, 0), Vector2(0.052, 0), Vector2(0.066, 0.03), Vector2(0.07, 0.08), Vector2(0.055, 0.14), Vector2(0.045, 0.175), Vector2(0.056, 0.21), Vector2(0.053, 0.21), Vector2(0.042, 0.175), Vector2(0.052, 0.14), Vector2(0.066, 0.08), Vector2(0.062, 0.03), Vector2(0.05, 0.006), Vector2(0, 0.006)]
	lathe(jug, Vector3.ZERO, GLASS, _pitcher)
	var lip := part(Shapes.sphere(Vector3(0.05, 0.022, 0.036), Blocks.material(GLASS)), Vector3(0.058, 0.205, 0), _pitcher)
	lip.rotation.z = 0.35
	tube([Vector3(-0.045, 0.19, 0), Vector3(-0.085, 0.185, 0), Vector3(-0.105, 0.15, 0), Vector3(-0.1, 0.1, 0), Vector3(-0.068, 0.065, 0)], 0.008, GLASS, _pitcher)
	_inside = pivot(Vector3(0, 0.007, 0), _pitcher)
	var load_of_water: Array[Vector2] = [Vector2(0, 0), Vector2(0.049, 0), Vector2(0.061, 0.028), Vector2(0.065, 0.075), Vector2(0.056, 0.115), Vector2(0, 0.115)]
	lathe(load_of_water, Vector3.ZERO, WATER, _inside)
	var tumbler: Array[Vector2] = [Vector2(0, 0), Vector2(0.03, 0), Vector2(0.037, 0.11), Vector2(0.034, 0.11), Vector2(0.028, 0.01), Vector2(0, 0.01)]
	lathe(tumbler, Vector3(0.1, 0.012, 0), GLASS)
	_water = pivot(Vector3(0.1, 0.023, 0))
	var drink: Array[Vector2] = [Vector2(0, 0), Vector2(0.027, 0), Vector2(0.0325, 0.085), Vector2(0, 0.085)]
	lathe(drink, Vector3.ZERO, WATER, _water)
	_stream = pivot(Vector3(0.1, 0.2, 0))
	cylinder(0.0035, 0.16, Vector3(0, -0.08, 0), WATER, _stream)
	_stream.visible = false
	_handle = handle("Pour from the pitcher", Vector3(0.24, 0.26, 0.2), Vector3(-0.11, 0.13, 0), func(_player: Player) -> void:
		if not _busy:
			try_out("glass:pour"))
	_drink = handle("Drink the prop water", Vector3(0.1, 0.16, 0.12), Vector3(0.1, 0.08, 0), _sip)
	add_card(Vector3(0.0, 0.0, 0.13))
	_level(0.0)


func perform(effect: String) -> void:
	super(effect)
	if _busy:
		return
	_busy = true
	if poured >= FULL: # Somebody drank it while nobody was looking.
		poured = 0
	poured += 1
	var tween := create_tween()
	tween.tween_property(_pitcher, "position", Vector3(0.015, 0.16, 0), 0.22).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_pitcher, "rotation:z", -1.05, 0.26)
	tween.tween_callback(func() -> void:
		_stream.visible = true
		sound("radio_glass_pour", Vector3(0.1, 0.1, 0), 0.0, 0.92 + poured * 0.06))
	tween.tween_method(_level, (poured - 1.0) / FULL, float(poured) / FULL, 1.75)
	tween.tween_callback(func() -> void: _stream.visible = false)
	tween.tween_property(_pitcher, "rotation:z", 0.0, 0.25)
	tween.parallel().tween_property(_pitcher, "position", Vector3(-0.1, 0.012, 0), 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _busy = false)


func _sip(_player: Player) -> void:
	if _busy:
		return
	poured = 0
	_level(0.0)
	sound("slurp", Vector3(0.1, 0.1, 0), -10.0, 1.1)
	Captions.say(self, "Room temperature. The room has been like this for a while.")


func _level(full: float) -> void:
	_water.visible = full > 0.01
	_water.scale = Vector3(lerpf(0.9, 1.0, full), maxf(full, 0.01), lerpf(0.9, 1.0, full))
	_drink.enabled = full > 0.01
