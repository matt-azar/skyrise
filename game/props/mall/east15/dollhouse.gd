extends Prop
## The mall itself at one to thirty-two, the right way round, with one small
## resident who stands wherever the player stands. Tap on its roof and somebody
## taps on the real one.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const S := 1.0 / 32.0
const BASE := 0.66 # The top of the plinth.
const WELL := Rect2(-7, 4.4, 14, 8.2)

var taps := 0

var _figure: Node3D
var _floor: Node3D
var _clock := 0.0
var _goal := Vector3.ZERO
var _busy := false


func _ready() -> void:
	Kit.gather(self)
	var walls := Kit.new()
	var glow := Kit.new()
	for storey: int in 4:
		_build_storey(walls, glow, storey)
	_build_roof(walls)
	part(walls.mesh(0.75), Vector3.ZERO)
	part(glow.mesh(0.5, 0.0, 1.25), Vector3.ZERO)
	_figure = pivot(Vector3(0, BASE, 0))
	var kit := Kit.new()
	kit.rod(0.0105, 0.036, Kit.at(0, 0.018, 0), "#3a5fb0", 0.006, 10)
	kit.ball(Vector3.ONE * 0.016, Kit.at(0, 0.044, 0), "#f0c8a0", 10)
	kit.ball(Vector3(0.017, 0.01, 0.017), Kit.at(0, 0.0495, -0.0005), "#4a3020", 10)
	part(kit.mesh(0.5), Vector3.ZERO, _figure)
	handle("Tap on the roof", Vector3(1.3, 0.08, 1.0), Vector3(0, BASE + 16.2 * S + 0.03, 0), _tap)
	var at := get_parent()
	while at != null and not at.get_parent() is FloorManager:
		at = at.get_parent()
	_floor = at as Node3D


func _process(delta: float) -> void:
	_clock += delta
	if _clock > 0.12:
		_clock = 0.0
		var player := Kit.player(self)
		if player == null or _floor == null:
			return
		var at := _floor.to_local(player.global_position)
		_figure.visible = at.y > -1.0 and at.y < 15.9 and absf(at.x) < 20.0 and absf(at.z) < 15.0
		_goal = Vector3(at.x, at.y, at.z) * S + Vector3.UP * BASE
		_figure.rotation.y = player.yaw + PI
		if _figure.position.distance_to(_goal) > 0.12:
			_figure.position = _goal
	if _figure.visible:
		_figure.position = _figure.position.move_toward(_goal, delta * 5.5 * S)


func _tap(player: Player) -> void:
	sound("mall_toys_tap", Vector3(0, 1.17, 0), -8.0)
	if _busy:
		return
	_busy = true
	taps += 1
	await get_tree().create_timer(1.1, false).timeout
	if not is_instance_valid(player):
		return
	sound("mall_toys_boom", Vector3(0, 6.0, 0), 4.0)
	var shake := create_tween()
	shake.tween_property(player, "rumble", 0.014, 0.08)
	shake.tween_property(player, "rumble", 0.0, 1.1)
	await shake.finished
	_busy = false


## A slab with its light underneath, and the shops of one storey standing on it.
func _build_storey(walls: Kit, glow: Kit, storey: int) -> void:
	var y := storey * 4.0
	var floors: Array[Array] = [[Rect2(-10.2, -7.4, 20.4, 22.4), "#e8dccc"]]
	match storey:
		0: floors.append_array([[Rect2(-20, -15, 9.8, 30), "#eaa888"], [Rect2(10.2, -15, 9.8, 30), "#d8c0a8"], [Rect2(-10.2, -15, 20.4, 7.6), "#1f8a86"]])
		1: floors.append_array([[Rect2(-20, -15, 9.8, 10), "#8a94a8"], [Rect2(-20, -5, 9.8, 20), "#6a3a62"], [Rect2(10.2, -15, 9.8, 10), "#e48ab0"], [Rect2(10.2, -5, 9.8, 20), "#f0b040"], [Rect2(-10.2, -15, 20.4, 7.6), "#58a0a8"]])
		2: floors.append_array([[Rect2(-20, -15, 9.8, 30), "#5a7a9a"], [Rect2(10.2, -15, 9.8, 30), "#b86a5a"], [Rect2(-10.2, -15, 20.4, 7.6), "#7a5a8a"]])
		_: floors.append_array([[Rect2(-20, -15, 9.8, 30), "#5aa860"], [Rect2(10.2, -15, 9.8, 30), "#4a3a6a"], [Rect2(-10.2, -15, 20.4, 7.6), "#c0a060"]])
	for each: Array in floors:
		for piece: Rect2 in FloorGeometry.without(each[0], WELL if storey > 0 else Rect2()):
			_flat(walls, piece, y - 0.12, 0.24, each[1])
			if storey > 0:
				_flat(glow, piece.grow(-0.25), y - 0.27, 0.05, "#ffe2b4")
	# The elevator's core, shop fronts and outer walls.
	_wall(walls, Rect2(-8, -5, 16, 6.3), y, 3.7, "#1f8a86")
	_flat(walls, Rect2(-0.6, 1.3, 1.2, 0.12), y + 1.2, 2.3, "#c8ccd4")
	for side: float in [-1.0, 1.0]:
		for span: Array in [[-15.0, -7.2], [-5.2, -4.0], [-1.2, 3.0], [6.6, 7.4], [10.6, 11.2], [14.0, 15.0]]:
			_wall(walls, Rect2(side * 10.2 - 0.12, span[0], 0.24, float(span[1]) - float(span[0])), y, 3.7, "#4a2246")
		_wall(walls, Rect2(side * 10.2 - 0.14, -5.0, 0.28, 20.0), y + 2.8, 0.9, ["#eaa888", "#d86c9c", "#58e0d8", "#f0b040"][storey])
		_wall(walls, Rect2(minf(side * 10.2, side * 20.0), -5.1, 9.8, 0.2), y, 3.7, "#e2bda4")
		for z: int in 8:
			_wall(walls, Rect2(side * 19.85 - 0.15, -15.0 + z * 4.24, 0.3, 0.32), y, 3.76, "#f4e3cc")
	for span: Array in [[-10.2, -7.8], [-3.8, -1.6], [1.6, 3.8], [7.8, 10.2]]:
		_wall(walls, Rect2(span[0], -7.52, float(span[1]) - float(span[0]), 0.24), y, 3.7, "#4a2246")
	_wall(walls, Rect2(-20, -15, 40, 0.3), y, 3.76, "#e2bda4")
	for x: int in 11:
		_wall(walls, Rect2(-20.0 + x * 3.97, 14.7, 0.3, 0.3), y, 3.76, "#f4e3cc")
	for x: float in [-7.4, 7.4]:
		for z: float in [4.05, 12.95]:
			_wall(walls, Rect2(x - 0.3, z - 0.3, 0.6, 0.6), y, 3.7, "#1f8a86")
	# Shelves and counters, as much as shows at this size.
	var dice := RandomNumberGenerator.new()
	dice.seed = 40 + storey
	for n: int in 34:
		var side := -1.0 if n % 2 else 1.0
		var at := Vector2(side * dice.randf_range(12.0, 18.4), dice.randf_range(-13.6, 13.4))
		if absf(at.y + 5.0) < 1.0:
			continue
		var turned := dice.randf() < 0.5
		_wall(walls, Rect2(at, Vector2(1.6, 0.6) if turned else Vector2(0.6, 1.6)), y, dice.randf_range(0.8, 1.9), ["#d8443c", "#f0b040", "#f4e3cc", "#3a5fb0", "#5aa860", "#d86c9c"][n % 6])
	if storey == 1: # The dollhouse, in the toy store, in the dollhouse.
		_wall(walls, Rect2(16.1, 9.1, 1.3, 1.0), y, 1.15, "#ffffff")
	if storey == 0: # The fountain.
		walls.rod(2.1 * S, 0.5 * S, Kit.at(0, BASE + 0.4 * S, 8.5 * S), "#f4e3cc")
		walls.rod(1.8 * S, 0.1 * S, Kit.at(0, BASE + 0.66 * S, 8.5 * S), "#58c8d8")
		walls.rod(0.3 * S, 1.6 * S, Kit.at(0, BASE + 1.0 * S, 8.5 * S), "#f4e3cc")
	if storey < 3:
		for x: float in [-6.15, 6.15, -4.65]:
			var from := Vector3(x, y, 12.6) * S
			var to := Vector3(x, y + 4.0, 5.67) * S
			var middle := (from + to) / 2.0 + Vector3.UP * BASE
			walls.box(Vector3(1.2 * S, 0.5 * S, from.distance_to(to)), Transform3D(Basis.looking_at(to - from), middle), "#c0c4cc" if x != -4.65 else "#e8dccc")
	if storey > 0:
		for edge: Rect2 in [Rect2(-7.05, 4.4, 0.08, 8.2), Rect2(6.97, 4.4, 0.08, 8.2), Rect2(-7, 4.35, 14, 0.08), Rect2(-7, 12.57, 14, 0.08)]:
			_wall(walls, edge, y, 0.95, "#d8dce4")


func _build_roof(walls: Kit) -> void:
	for piece: Rect2 in FloorGeometry.without(Rect2(-20.4, -15.4, 40.8, 30.8), WELL):
		_flat(walls, piece, 15.98, 0.36, "#6a3a62")
	_flat(walls, Rect2(-6, -4, 12, 5), 16.4, 0.7, "#4a2246")


static func _flat(kit: Kit, rect: Rect2, y: float, thick: float, color: String) -> void:
	var middle := rect.get_center()
	kit.box(Vector3(rect.size.x, thick, rect.size.y) * S, Kit.at(middle.x * S, BASE + y * S, middle.y * S), color)


static func _wall(kit: Kit, rect: Rect2, y: float, high: float, color: String) -> void:
	_flat(kit, rect, y + high / 2.0, high, color)


class FloorGeometry:
	## What is left of a rectangle outside a hole, in up to four pieces.
	static func without(whole: Rect2, hole: Rect2) -> Array[Rect2]:
		var cut := whole.intersection(hole)
		if not cut.has_area():
			return [whole]
		var pieces: Array[Rect2] = [
			Rect2(whole.position, Vector2(whole.size.x, cut.position.y - whole.position.y)),
			Rect2(whole.position.x, cut.end.y, whole.size.x, whole.end.y - cut.end.y),
			Rect2(whole.position.x, cut.position.y, cut.position.x - whole.position.x, cut.size.y),
			Rect2(cut.end.x, cut.position.y, whole.end.x - cut.end.x, cut.size.y),
		]
		return pieces.filter(func(piece: Rect2) -> bool: return minf(piece.size.x, piece.size.y) > 0.01)
