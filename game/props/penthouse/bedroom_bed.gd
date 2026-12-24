extends PenthouseRoom
## A bed to lie on. The lamps go down, there is a dream, and it is still 9:40.

## The guest's bed is made for somebody else.
@export var guest := false

const TOP := 0.6 # The mattress.
const GUEST_DREAM := 7

var nights := 0
var size := Vector2(2.0, 2.15)

var _station: PropStation
var _night := 0 # Counts lie-downs, so an old dream stops when a new one starts.
var _layer: CanvasLayer
var _black: ColorRect
var _asleep := false
var _dimming: Array[Tween] = []


func _ready() -> void:
	remember()
	if guest:
		size = Vector2(1.5, 2.05)
	_make_covers()
	await FloorManager.breathe(self)
	_station = station("Lie down", "", Vector3(size.x + 0.1, TOP + 0.02, size.y + 0.06), Vector3(0, (TOP + 0.02) / 2.0, 0),
			Vector3(-size.x * 0.22, TOP + 0.3, -size.y * 0.33), Vector3(size.x * 0.12, TOP + 0.62, size.y * 1.3))
	_station.field_of_view = 80.0
	_station.hint = "[Space]  Close your eyes      [Esc]  Get up"
	_station.began.connect(_lie_down)
	_station.finished.connect(_get_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not _asleep:
			_sleep())


func more() -> Variant:
	return nights


func restore_more(state: Variant) -> void:
	nights = int(state)


func _make_covers() -> void:
	var linen := cloth("pent_cream")
	# The sheet, and the cover turned down over it.
	part(draped(Vector2(size.x - 0.06, size.y - 0.1), 0.1, 0.1, 0.004, linen, 1.0), Vector3(0, TOP + 0.006, 0.02))
	var length := size.y * 0.66
	part(draped(Vector2(size.x + 0.03, length), 0.34, 0.3, 0.011, cloth("pent_velvet"), 4.0), Vector3(0, TOP + 0.035, size.y / 2.0 - length / 2.0 + 0.02))
	var fold := part(draped(Vector2(size.x + 0.08, 0.3), 0.3, 0.0, 0.007, linen, 7.0, 30), Vector3(0, TOP + 0.066, size.y / 2.0 - length + 0.13))
	fold.name = "Fold"
	if not guest: # A folded throw across the foot, not quite straight.
		var throw := part(draped(Vector2(size.x + 0.09, 0.5), 0.26, 0.0, 0.008, cloth("pent_rust"), 9.0, 30), Vector3(0.01, TOP + 0.066, size.y / 2.0 - 0.42))
		throw.rotation.y = 0.035


func _lie_down() -> void:
	_night += 1
	sound(S + "bed", Vector3(0, TOP, 0), -6.0)
	var night := _night
	if await pause(2.6) and _night == night and _station.in_use() and not _asleep:
		_sleep()


func _sleep() -> void:
	_asleep = true
	var night := _night
	_station.say_hint("[Esc]  Wake up")
	var lamps := _lamps()
	var was: Array[bool] = []
	for one: Node3D in lamps:
		was.append(one.get(&"is_on"))
		var bulb := one.get(&"light") as OmniLight3D
		var dim := create_tween()
		dim.tween_property(bulb, "light_energy", 0.0, 2.2)
		_dimming.append(dim)
	_layer = CanvasLayer.new()
	_layer.layer = 0 # Under the captions.
	add_child(_layer)
	_black = ColorRect.new()
	_black.color = Color("0a0d0f")
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.modulate.a = 0.0
	_layer.add_child(_black)
	sound(S + "dream", Vector3(0, TOP + 0.4, 0), -8.0)
	create_tween().tween_property(_black, "modulate:a", 1.0, 2.4)
	var going := func() -> bool: return _asleep and _night == night and _station.in_use()
	if await pause(2.6) and going.call():
		var number := GUEST_DREAM if guest else nights % GUEST_DREAM
		var dream := PenthouseDream.new(number)
		_black.add_child(dream)
		dream.modulate.a = 0.0
		var fade := create_tween()
		fade.tween_property(dream, "modulate:a", 1.0, 1.2)
		fade.tween_interval(5.6)
		fade.tween_property(dream, "modulate:a", 0.0, 1.2)
		if await pause(1.4) and going.call():
			Captions.say(self, PenthouseDream.WORDS[number], 5.4)
			await pause(6.8)
	if not is_inside_tree() or _night != night:
		return
	var slept: bool = going.call()
	_stop_dimming()
	for i: int in lamps.size():
		if is_instance_valid(lamps[i]):
			lamps[i].call(&"switch", was[i])
	if not slept:
		return
	nights += 1
	if not guest and nights % 3 == 0 and lamps.size() > 1: # Somebody turned the other one on. Or off.
		lamps[1].call(&"switch", not was[1])
	create_tween().tween_property(_black, "modulate:a", 0.0, 1.8)
	Captions.say(self, "You wake on top of the covers, as you were asked. 9:40." if guest else ["You wake. It is 9:40.", "9:40. You feel rested, at least.", "Awake. Still 9:40. The other side of the bed is cool.", "9:40, says the clock, as if you had asked."][(nights - 1) % 4], 4.0)
	fact("dream")
	if await pause(1.8) and _night == night:
		_end_dream()


func _get_up() -> void:
	_night += 1
	_end_dream()
	_stop_dimming()
	if is_inside_tree():
		for one: Node3D in _lamps():
			one.call(&"switch", one.get(&"is_on"))
		sound(S + "bed", Vector3(0, TOP, 0), -10.0, 1.15)


func _end_dream() -> void:
	_asleep = false
	if _layer != null:
		_layer.queue_free()
		_layer = null
	_station.say_hint("[Space]  Close your eyes      [Esc]  Get up")


func _stop_dimming() -> void:
	for dim: Tween in _dimming:
		dim.kill()
	_dimming.clear()


## The lamps beside this bed, nearest the sleeper first.
func _lamps() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for node: Node in get_tree().get_nodes_in_group(&"penthouse_bedside_lamps"):
		if (node as Node3D).global_position.distance_to(global_position) < 3.2:
			found.append(node as Node3D)
	var pillow := to_global(Vector3(-size.x * 0.22, TOP, -size.y * 0.33))
	found.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(pillow) < b.global_position.distance_to(pillow))
	return found
