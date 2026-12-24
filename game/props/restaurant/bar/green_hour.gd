class_name RestBarGreen
extends Prop
## The green hour. After an absinthe the bar is a little greener for a minute or two, and
## a dragonfly has settled in the wallpaper. It moves when nobody looks, and is gone when
## the hour is over. The player's hands and feet are left alone.

const GROUP := &"rest_bar_green"
const SECONDS := 100.0
const TINT := 0.055
## Where it can sit, from the prop's origin, and the way the wall faces.
const SPOTS: Array[Array] = [
	[Vector3(-3.83, 2.32, 0.95), 90.0], [Vector3(-1.05, 2.25, 4.58), 180.0], [Vector3(3.88, 2.3, 1.95), -90.0], [Vector3(3.88, 1.95, -1.5), -90.0], [Vector3(-3.83, 2.2, 3.75), 90.0],
]
const LINES: Array[String] = ["Gilt and green, part of the paper. It was not here before.", "The same dragonfly. The other wall.", "Paint. A little warm.", "It holds very still for something that keeps moving."]

var left := 0.0

var _fly: Node3D
var _spot := -1
var _touched := 0
var _busy := false
var _sheet: ColorRect


## Starts it, wherever the glass was emptied on this floor.
static func begin(from: Node, strength := 1.0) -> void:
	var made := from.get_tree().get_first_node_in_group(GROUP) as RestBarGreen
	if made != null:
		made.start(strength)


func _ready() -> void:
	add_to_group(GROUP)
	_fly = pivot(Vector3.ZERO)
	var wing := "#2b8a7a r0.35 g0.12"
	for side: float in [-1.0, 1.0]:
		for pair: int in 2:
			var outline := PackedVector2Array()
			var long := 0.17 - 0.03 * pair
			for i: int in 12:
				var turn := TAU * i / 12.0
				outline.append(Vector2(side * (long / 2.0 + cos(turn) * long / 2.0), sin(turn) * 0.024 * (1.25 - 0.4 * cos(turn))))
			var one := part(Shapes.prism(outline, 0.002, Blocks.material(wing)), Vector3(0, 0.03 - pair * 0.03, 0.004), _fly)
			one.rotation.z = side * (0.22 - pair * 0.42)
			tube([Vector3(0, 0, 0.001), Vector3(side * long * 0.5, 0.006, 0.001), Vector3(side * long * 0.96, 0, 0.001)], 0.0016, RestDish.GILT, one)
	tube([Vector3(0, 0.05, 0.006), Vector3(0, 0.01, 0.008), Vector3(0.004, -0.07, 0.007), Vector3(-0.004, -0.15, 0.005), Vector3(0.012, -0.21, 0.004)], 0.0065, RestDish.GILT, _fly)
	ball(0.012, Vector3(0, 0.062, 0.008), "#14565c r0.2", _fly)
	handle("Touch the dragonfly", Vector3(0.36, 0.34, 0.08), Vector3(0, -0.05, 0.03), _touch, _fly)
	_fly.hide()
	(_fly.get_child(-1) as Interactable).collision_layer = 0
	set_process(false)
	Blocks.light_from_probes(self)


func start(strength := 1.0) -> void:
	left = SECONDS * clampf(strength, 0.4, 1.0)
	if _sheet == null:
		var layer := CanvasLayer.new()
		layer.layer = 0 # Under all words.
		add_child(layer)
		_sheet = ColorRect.new()
		_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
		_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheet.color = Color(0.45, 0.9, 0.35, 0.0)
		layer.add_child(_sheet)
	_sheet.show()
	set_process(true)
	_flit()


func _process(delta: float) -> void:
	left = maxf(left - delta, 0.0)
	_sheet.color.a = move_toward(_sheet.color.a, TINT * minf(left / 12.0, 1.0), delta * 0.012)
	if left <= 0.0 and _sheet.color.a <= 0.001:
		_sheet.hide()
		set_process(false)


## Waits until nobody sees where it is or where it goes, and moves it there.
func _flit() -> void:
	if _busy:
		return
	_busy = true
	while is_inside_tree():
		var restaurant := Personne.of(self)
		if restaurant == null:
			break
		var to := (_spot + 1 + randi_range(0, 1)) % SPOTS.size() if left > 0.0 else -1
		if _is_free(restaurant, _spot) and _is_free(restaurant, to):
			var was := _spot
			_put(to)
			if to < 0:
				break
			if was >= 0:
				sound("restaurant_bar_wings", _fly.position, -20.0)
			await get_tree().create_timer(9.0, false).timeout
		else:
			await get_tree().create_timer(0.5, false).timeout
	_busy = false


func _is_free(restaurant: Personne, spot: int) -> bool:
	return spot < 0 or not restaurant.is_watched(to_global(SPOTS[spot][0]))


func _put(spot: int) -> void:
	_spot = spot
	_fly.visible = spot >= 0
	(_fly.get_child(-1) as Interactable).collision_layer = Interactable.LAYER if spot >= 0 else 0
	if spot >= 0:
		_fly.position = SPOTS[spot][0]
		_fly.rotation = Vector3(0, deg_to_rad(SPOTS[spot][1]), 0) + Vector3(0, 0, 0.25)


func is_out() -> bool:
	return _spot >= 0


func _touch(_player: Player) -> void:
	Captions.say(self, LINES[_touched % LINES.size()])
	_touched += 1
	sound("click", _fly.position, -26.0, 0.6)
