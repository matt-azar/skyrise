extends HauntedSleep
## A jug and basin, and a small mirror that shows the room. Pour, wash, and
## empty it. The stand is data. The origin is on the floor at the wall.

const RIM := Vector3(-0.1, 0.84, 0.25)
const WASHED: Array[String] = ["Cold. Wider awake than you meant to be.", "The water is gray. You were not that dirty.", "Somebody holds out a towel. You take it before you think."]

var full := false

var _water: MeshInstance3D
var _jug: Node3D
var _basin: Interactable
var _washes := 0
var _busy := false


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.09, 0.012), Vector2(0.15, 0.06), Vector2(0.2, 0.115), Vector2(0.212, 0.12), Vector2(0.196, 0.112), Vector2(0.145, 0.065), Vector2(0.08, 0.02), Vector2(0, 0.018)] as Array[Vector2], RIM, "#d8d6cc r0.15")
	lathe([Vector2(0.2005, 0.113), Vector2(0.213, 0.118), Vector2(0.2145, 0.121), Vector2(0.2, 0.116)] as Array[Vector2], RIM, "#4a3a56 r0.3")
	_water = cylinder(0.168, 0.004, RIM + Vector3(0, 0.082, 0), "#5a6a6c r0.04 a0.72")
	_jug = pivot(Vector3(0.29, 0.84, 0.23))
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.095, 0.06), Vector2(0.1, 0.12), Vector2(0.07, 0.2), Vector2(0.052, 0.25), Vector2(0.07, 0.31), Vector2(0.064, 0.308), Vector2(0.046, 0.25), Vector2(0, 0.24)] as Array[Vector2], Vector3.ZERO, "#d8d6cc r0.15", _jug)
	tube([Vector3(0.06, 0.29, 0), Vector3(0.12, 0.27, 0), Vector3(0.14, 0.2, 0), Vector3(0.12, 0.12, 0), Vector3(0.095, 0.1, 0)] as Array[Vector3], 0.01, "#d8d6cc r0.15", _jug)
	lathe([Vector2(0.0985, 0.1), Vector2(0.1015, 0.11), Vector2(0.1005, 0.13)] as Array[Vector2], Vector3.ZERO, "#4a3a56 r0.3", _jug)
	fuse(_jug)
	var glass := HotelBallMirror.new()
	glass.wide = 0.34
	glass.high = 0.46
	glass.reach = 2.0
	glass.position = Vector3(-0.05, 1.56, 0.05)
	add_child(glass)
	handle("Pour the water", Vector3(0.26, 0.34, 0.24), _jug.position + Vector3(0.02, 0.16, 0), _pour)
	_basin = handle("", Vector3(0.4, 0.14, 0.4), RIM + Vector3(0, 0.07, 0), _use_basin)
	_fill(false)


func capture() -> Variant:
	return full


func restore(state: Variant) -> void:
	_fill(bool(state))


func _fill(now: bool) -> void:
	full = now
	_water.visible = now
	_basin.prompt = "Wash your face" if now else "Look in the basin"


func _pour(_player: Player) -> void:
	if _busy:
		return
	if full:
		_fill(false)
		sound("hotel_drain", RIM, -14.0, 1.3)
		Captions.say(self, "You empty the basin into the pail.")
		return
	_busy = true
	var home := _jug.transform
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_jug, "position", RIM + Vector3(0.24, 0.2, 0), 0.4)
	tween.tween_property(_jug, "rotation:z", 0.95, 0.35)
	tween.tween_callback(sound.bind("hotel_pour", RIM, -8.0))
	tween.tween_interval(1.3)
	tween.tween_callback(_fill.bind(true))
	tween.tween_property(_jug, "transform", home, 0.6)
	tween.tween_callback(func() -> void: _busy = false)


func _use_basin(_player: Player) -> void:
	if not full:
		Captions.say(self, "A crack shaped like a river. The jug is full. It is always full.")
		return
	sound("hotel_splash", RIM, -10.0, 1.2)
	say_next(WASHED, _washes)
	_washes += 1
