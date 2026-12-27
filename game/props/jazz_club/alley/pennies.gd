class_name LullAlleyPennies
extends Prop
## Pitching pennies. Five from the chalk line, and the nearest to the wall counts. The house rule
## is on the bricks, with everybody's best. A penny that leans on the wall can't be beaten.
##
## The origin is on the ground at the wall. The player stands at +Z.

const LINE := 2.45
const COINS := 5
const RADIUS := 0.0145
const THICK := 0.0028
const HINT := "[A] [D]  Aim      Hold [Space]  Swing, then let go to throw      [Esc]  Stop"
const FROM := Vector3(0.12, 0.95, LINE + 0.12)
const WALL := 0.004
const LEANING := 0.0
const BOARD: Array[Array] = [["Pearl", 0.25], ["Hatch", 0.625], ["Smoke", 1.125], ["Otis", 2.5]]


class Penny extends RefCounted:
	var node: MeshInstance3D
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	var spin := 0.0
	var turn := 0.0
	var flying := false
	var down := false
	var leans := false
	var hits := 0


var best := -1.0 # Inches, or below 0 for none.
var pennies: Array[Penny] = []
var thrown := 0

var _station: PropStation
var _marks: Label3D
var _charging := false
var _swing := 0.0
var _aim := 0.0
var _hand: Node3D
var _gauge: MeshInstance3D
var _last_throw: MeshInstance3D ## Where the gauge ended for the last penny.
var _over := 0.0
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	remember()
	_dice.seed = 11
	var chalk := "#d8d4c8 r1"
	for i: int in 7: # The line, by hand, on cobbles.
		box(Vector3(0.19, 0.002, 0.018), Vector3(-0.57 + i * 0.19, 0.004, LINE + 0.012 * sin(i * 2.3)), chalk).rotation.y = 0.05 * sin(i * 3.1)
	words("PENNIES", 0.075, Vector3(0, 1.86, 0.008), Color(0.85, 0.84, 0.78, 0.85), "hand")
	_marks = words("", 0.066, Vector3(0, 1.79, 0.008), Color(0.85, 0.84, 0.78, 0.8), "hand")
	_marks.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_marks.position.y = 1.8
	var tin := pivot(Vector3(0.62, 0, LINE + 0.05)) # A tobacco tin of them.
	rounded(Vector3(0.17, 0.05, 0.11), 0.012, Vector3(0, 0.025, 0), "#7a2a24 r0.4 m0.3", tin)
	var pile: Array = []
	for i: int in 16:
		pile.append([Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(RADIUS, 0), Vector2(RADIUS, THICK), Vector2(0, THICK)]), Blocks.material("#a5623c r0.35 m0.9"), 12),
				Transform3D(Basis.from_euler(Vector3(_dice.randf_range(-0.4, 0.4), 0, _dice.randf_range(-0.4, 0.4))), Vector3(_dice.randf_range(-0.055, 0.055), 0.05 + _dice.randf() * 0.012, _dice.randf_range(-0.03, 0.03)))])
	part(LullAlley.joined(pile), Vector3.ZERO, tin)
	for i: int in COINS:
		var penny := Penny.new()
		penny.node = part(Shapes.lathe(PackedVector2Array([Vector2(0, -THICK / 2.0), Vector2(RADIUS, -THICK / 2.0), Vector2(RADIUS, THICK / 2.0), Vector2(0, THICK / 2.0)]), Blocks.material("#b46a3e r0.3 m0.9"), 18), Vector3.ZERO)
		penny.node.visible = false
		pennies.append(penny)
	_hand = pivot(FROM)
	_gauge = box(Vector3(0.012, 0.012, 0.2), Vector3(0, 0, -0.1), "#ffd08a g0.8 a0.6", _hand)
	_gauge.visible = false
	_last_throw = box(Vector3(0.06, 0.006, 0.006), Vector3.ZERO, "#fff0cf g0.8 a0.8", _hand)
	_last_throw.visible = false
	_station = station("Pitch pennies", HINT, Vector3(0.36, 0.2, 0.3), Vector3(0.62, 0.08, LINE + 0.05), Vector3(0.0, 1.45, LINE + 0.42), Vector3(0, 0.2, 0.0))
	_station.field_of_view = 48.0
	_station.began.connect(func() -> void:
		_new_round()
		set_process(true))
	_station.finished.connect(func() -> void:
		_gauge.visible = false
		_last_throw.visible = false
		_charging = false)
	set_process(false)
	_write()


static func inches(value: float) -> String:
	if value <= 0.01:
		return "leaning"
	var eighths := maxi(roundi(value * 8.0), 1)
	var whole := eighths / 8
	var rest := eighths % 8
	var part_ := "" if rest == 0 else {1: "1/8", 2: "1/4", 3: "3/8", 4: "1/2", 5: "5/8", 6: "3/4", 7: "7/8"}[rest] as String
	return ("%d %s" % [whole, part_] if whole > 0 and rest > 0 else str(whole) if rest == 0 else part_) + " in."


func _write() -> void:
	var rows := BOARD.duplicate()
	if best >= 0.0:
		rows.append(["You", best])
		rows.sort_custom(func(a: Array, c: Array) -> bool: return float(a[1]) < float(c[1]))
	var text := ""
	for row: Array in rows:
		text += "%s   %s\n" % [row[0], inches(row[1])]
	_marks.text = text.strip_edges()


## Says how many pennies are thrown, where the last one lies and which is nearest.
func _tell() -> void:
	var line := HINT
	var nearest := INF
	var last := 0
	for i: int in thrown:
		if pennies[i].down:
			last = i
			nearest = minf(nearest, reach(pennies[i]))
	if nearest < INF:
		line += "      Penny %d of %d:  %s      Nearest:  %s" % [last + 1, COINS, inches(reach(pennies[last])), inches(nearest)]
	_station.say_hint(line)


func _new_round() -> void:
	thrown = 0
	_over = 0.0
	for penny: Penny in pennies:
		penny.node.visible = false
		penny.flying = false
		penny.down = false
		penny.leans = false
	_tell()


## Throws the next penny. `power` runs from 0 to 1 and `aim` in degrees.
func throw(power: float, aim: float) -> void:
	if thrown >= COINS:
		return
	var penny := pennies[thrown]
	thrown += 1
	penny.at = FROM
	var pace := lerpf(1.7, 5.2, power)
	penny.speed = Vector3(sin(deg_to_rad(aim)) * pace, 0.9 + power * 0.5, -cos(deg_to_rad(aim)) * pace)
	penny.spin = 22.0 + _dice.randf() * 14.0
	penny.turn = 0.0
	penny.hits = 0
	penny.flying = true
	penny.down = false
	penny.leans = false
	penny.node.visible = true
	sound("bowling_bar_coin", FROM, -20.0, 1.5)


func _process(delta: float) -> void:
	if _station.in_use():
		_aim_and_swing(delta)
	var moving := false
	for penny: Penny in pennies:
		if penny.flying:
			var steps := maxi(ceili(delta / 0.004), 1)
			for i: int in steps:
				if penny.flying:
					_step(penny, delta / steps)
			_pose(penny)
			moving = true
	if moving:
		return
	if thrown >= COINS:
		if is_zero_approx(_over):
			_judge()
		_over += delta
		if _over > 3.2 and _station.in_use():
			_new_round()
	if not _station.in_use():
		set_process(false)


func _aim_and_swing(delta: float) -> void:
	_aim = clampf(_aim + _station.stick().x * delta * 9.0, -9.0, 9.0)
	_hand.rotation.y = -deg_to_rad(_aim)
	var held := _station.is_held() and thrown < COINS
	if held:
		_charging = true
		_swing += delta / 1.3
		var power := pingpong(_swing, 1.0)
		_gauge.visible = true
		_gauge.scale.z = 0.4 + power * 3.2
		_gauge.position.z = -0.1 * _gauge.scale.z
	elif _charging:
		_charging = false
		_gauge.visible = false
		_last_throw.position.z = -0.2 * _gauge.scale.z
		_last_throw.visible = true
		throw(pingpong(_swing, 1.0), _aim)
		_swing = 0.0
	else:
		_swing = 0.0


func _step(penny: Penny, delta: float) -> void:
	penny.speed.y -= 9.8 * delta
	penny.at += penny.speed * delta
	penny.turn += penny.spin * delta
	if penny.at.z < WALL + RADIUS * 0.5 and penny.speed.z < 0.0:
		var hard := -penny.speed.z
		penny.speed.z *= -0.34
		penny.speed.x *= 0.7
		penny.at.z = WALL + RADIUS * 0.5
		if hard > 0.35:
			sound("jazz_alley_penny_wall", penny.at, lerpf(-22.0, -6.0, clampf(hard / 4.0, 0.0, 1.0)), randf_range(0.95, 1.08))
		elif penny.at.y < 0.03: # Rolled up gently and stayed.
			_settle(penny, true)
			return
	if penny.at.y < THICK / 2.0 + 0.003 and penny.speed.y < 0.0:
		penny.at.y = THICK / 2.0 + 0.003
		var fall := -penny.speed.y
		penny.hits += 1
		if fall > 0.5:
			sound("jazz_alley_penny", penny.at, lerpf(-20.0, -5.0, clampf(fall / 4.0, 0.0, 1.0)), randf_range(0.94, 1.1))
			penny.speed.y = fall * _dice.randf_range(0.26, 0.42) # Cobbles are never quite flat.
			penny.speed.x = penny.speed.x * 0.72 + _dice.randf_range(-0.09, 0.09) * fall
			penny.speed.z *= _dice.randf_range(0.6, 0.78)
			penny.spin *= 0.7
		else: # It slides.
			penny.speed.y = 0.0
			var flat := Vector3(penny.speed.x, 0, penny.speed.z)
			penny.spin = 0.0
			flat = flat.move_toward(Vector3.ZERO, 3.4 * delta)
			penny.speed = flat
			if flat.length() < 0.02:
				_settle(penny, penny.at.z < WALL + RADIUS * 0.8)


func _settle(penny: Penny, leans: bool) -> void:
	penny.flying = false
	penny.down = true
	penny.leans = leans
	penny.speed = Vector3.ZERO
	sound("jazz_alley_penny_spin", penny.at, -14.0, randf_range(0.95, 1.1))
	if _station.in_use():
		_tell()


func _pose(penny: Penny) -> void:
	if penny.leans:
		penny.node.transform = Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(penny.at.x, RADIUS * 0.92 + 0.003, WALL + RADIUS * 0.42))
	elif penny.down:
		penny.node.transform = Transform3D(Basis(Vector3.UP, penny.turn), penny.at)
	else:
		penny.node.transform = Transform3D(Basis(Vector3(0.96, 0.28, 0.0).normalized(), penny.turn), penny.at)


## How far a penny lies from the wall, in inches.
func reach(penny: Penny) -> float:
	return LEANING if penny.leans else maxf(penny.at.z - WALL - RADIUS, 0.003) * 39.37


func _judge() -> void:
	var nearest := INF
	for penny: Penny in pennies:
		nearest = minf(nearest, reach(penny))
	var better := best < 0.0 or nearest < best - 0.01
	if better:
		best = nearest
		_write()
		sound("bowling_chalk", Vector3(0, 1.6, 0.05), -8.0)
	Captions.say(self, ("It leans on the wall. Nothing can beat that." if nearest <= 0.01 else "Nearest: %s%s" % [inches(nearest), "  Your best so far." if better else ""]), 3.0)
	fact("jazz_alley_pennies")


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = float(state)
	_write()
