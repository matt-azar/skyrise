class_name MobyHoldDice
extends Prop
## Ship, captain and crew: a six, then a five, then a four, in three throws of five dice.
## The other two dice are the cargo, which is the score. Scores are chalked on a slate,
## and whoever sits across the table takes a turn when nobody is looking.
##
## The origin is on the table top. The player sits at +Z.

const SIDE := 0.017
const TRAY := Vector3(0, 0, -0.03)
const ROWS := 5

var mine: Array = []
var theirs: Array = []
var faces: Array[int] = [6, 5, 4, 3, 2]
var held: Array[bool] = [false, false, false, false, false]
var throws := 0
var rolling := false

var _dice: Array[MeshInstance3D] = []
var _cup: Node3D
var _slate: Label3D ## Yours.
var _other: Label3D ## Theirs.
var _station: PropStation
var _owed := false ## The other hand has a turn to take.


func _ready() -> void:
	remember()
	var still := MobyHoldKit.new()
	still.box(Vector3(0.2, 0.012, 0.26), Vector3(0.27, 0.006, -0.02), "pine", 0.004)
	still.box(Vector3(0.176, 0.004, 0.236), Vector3(0.27, 0.0125, -0.02), "#1d2022")
	still.box(Vector3(0.05, 0.008, 0.008), Vector3(0.24, 0.019, 0.085), "wax")
	# A round of canvas to throw on, hemmed with rope.
	still.turned([Vector2(0.15, 0.002), Vector2(0, 0.002)], TRAY, "canvas", Vector3.UP, 24)
	var hem: Array[Vector3] = []
	for i: int in 25:
		hem.append(TRAY + Vector3(cos(TAU * i / 24.0) * 0.15, 0.005, sin(TAU * i / 24.0) * 0.15))
	still.rod(hem, 0.005, "rope", 5)
	add_child(still.node(9.0))
	for i: int in 5:
		var die := MobyHoldKit.show(MobyHoldKit.shared("die", _die), 6.0)
		add_child(die)
		_dice.append(die)
	_cup = pivot(Vector3(-0.23, 0, 0.0))
	var cup := MobyHoldKit.new()
	cup.turned([Vector2(0.033, 0), Vector2(0.036, 0.09), Vector2(0.032, 0.09), Vector2(0.029, 0.01), Vector2(0, 0.01)], Vector3.ZERO, "leather", Vector3.UP, 16)
	cup.turned([Vector2(0.0365, 0.074), Vector2(0.038, 0.078), Vector2(0.0365, 0.082)], Vector3.ZERO, "brass", Vector3.UP, 16)
	_cup.add_child(cup.node(9.0))
	_slate = _column(0.23)
	_other = _column(0.31)
	_station = station("Throw dice", "[Space]  Throw    [Q]  Keep the cargo", Vector3(0.62, 0.16, 0.36), Vector3(0.02, 0.08, 0), Vector3(0.04, 0.42, 0.33), Vector3(0.05, 0, -0.02))
	_station.field_of_view = 48.0
	_station.pressed.connect(_press)
	_station.began.connect(func() -> void:
		if throws == 0:
			Captions.say(self, "Ship, captain and crew. A six, then a five, then a four. The other two are your cargo.", 5.0))
	var clock := Timer.new()
	clock.wait_time = 2.0
	clock.autostart = true
	clock.timeout.connect(_other_hand)
	add_child(clock)
	_lay()
	_write()


static func _die(kit: MobyHoldKit) -> void:
	kit.box(Vector3.ONE * SIDE, Vector3.ZERO, "bone", 0.0022)
	var spots: Dictionary = {1: [Vector2.ZERO], 2: [Vector2(-1, -1), Vector2(1, 1)], 3: [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)], 4: [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)]}
	spots[5] = spots[4] + [Vector2.ZERO]
	spots[6] = spots[4] + [Vector2(-1, 0), Vector2(1, 0)]
	for face: int in 6:
		var way := _out(face + 1)
		var along := Vector3(way.y, way.z, way.x)
		for spot: Vector2 in spots[face + 1]:
			var at := (along * spot.x + way.cross(along) * spot.y) * SIDE * 0.26
			kit.turned([Vector2(0.0016, 0), Vector2(0, 0.00015)], at + way * (SIDE / 2.0 + 0.0001), "dark", way, 6)


## Which way a face points on the die. Opposite faces make seven.
static func _out(face: int) -> Vector3:
	return [Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN][face - 1]


static func _showing(face: int, turn: float) -> Basis:
	return Basis(Vector3.UP, turn) * Basis(Quaternion(_out(face), Vector3.UP) if face != 6 else Quaternion(Vector3.RIGHT, PI))


func _place(i: int) -> Vector3:
	if held[i]: # Set in line, in the order they came.
		return TRAY + Vector3(-0.06 + 0.03 * i, SIDE / 2.0 + 0.003, -0.09)
	return TRAY + Vector3(sin(i * 2.4 + throws) * 0.06, SIDE / 2.0 + 0.003, 0.035 + cos(i * 2.4 + throws * 1.7) * 0.05)


func _lay() -> void:
	for i: int in 5:
		_dice[i].transform = Transform3D(_showing(faces[i], 0.0 if held[i] else i * 1.3 + throws), _place(i))


func _press(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and not event.is_echo():
		throw_dice()
	elif event.is_action_pressed(&"extra"):
		stand()


func throw_dice() -> void:
	if rolling:
		return
	if throws == 0:
		held.fill(false)
	rolling = true
	throws += 1
	for i: int in 5:
		_dice[i].visible = held[i]
	sound("moby_hold_dice_shake", Vector3(-0.1, 0.1, 0), -4.0)
	var home := Vector3(-0.23, 0, 0)
	var shake := create_tween()
	shake.tween_property(_cup, "position", Vector3(-0.1, 0.1, 0.06), 0.18)
	for i: int in 5:
		shake.tween_property(_cup, "position", Vector3(-0.1 + 0.02 * (i % 2), 0.1, 0.06), 0.07)
	shake.tween_property(_cup, "rotation:z", -2.0, 0.12)
	await shake.finished
	sound("moby_hold_dice_roll", TRAY, -3.0, randf_range(0.95, 1.05))
	for i: int in 5:
		if not held[i]:
			faces[i] = randi_range(1, 6)
	var roll := create_tween().set_parallel()
	for i: int in 5:
		if held[i]:
			continue
		_dice[i].visible = true
		_dice[i].position = Vector3(-0.09, 0.07, 0.05)
		roll.tween_property(_dice[i], "position", _place(i), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var last := _showing(faces[i], i * 1.3 + throws)
		var spin := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		var die := _dice[i]
		roll.tween_method(func(left: float) -> void: die.basis = last * Basis(spin, left * 11.0), 1.0, 0.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	roll.tween_property(_cup, "position", home, 0.4)
	roll.tween_property(_cup, "rotation:z", 0.0, 0.4)
	await roll.finished
	_keep_crew()
	rolling = false
	if throws >= 3:
		stand()


## Sets aside the ship, the captain and the crew, in that order. The first three places
## are theirs, so dice trade numbers to get there.
func _keep_crew() -> void:
	for want: int in [6, 5, 4]:
		var place := 6 - want
		if held[place]:
			continue
		var found := -1
		for i: int in range(place, 5):
			if faces[i] == want:
				found = i
				break
		if found < 0:
			break
		faces[found] = faces[place]
		faces[place] = want
		held[place] = true
	var slide := create_tween().set_parallel()
	_lay()
	for i: int in 3:
		if held[i]:
			var goal := _dice[i].position
			_dice[i].position = goal + Vector3(0, 0, 0.05)
			slide.tween_property(_dice[i], "position", goal, 0.25)
	if not held[0]:
		slide.tween_interval(0.01)
	Captions.say(self, ["No ship yet.", "A ship, and no captain.", "A ship and a captain. No crew.", "Ship, captain and crew, and a cargo of %d." % cargo()][held.count(true)], 2.5)


func cargo() -> int:
	return faces[3] + faces[4] if held[2] else 0


func stand() -> void:
	if rolling or throws == 0:
		return
	var score := cargo()
	mine.append(score)
	if mine.size() > ROWS:
		mine = mine.slice(-ROWS)
	throws = 0
	_owed = true
	sound("moby_hold_chalk", Vector3(0.27, 0, 0), -8.0)
	_write()
	Captions.say(self, "You chalk up %d. The cup is passed." % score if score > 0 else "Nothing to chalk up. The cup is passed.", 3.0)


## Whoever sits across the table chalks a score too, unwatched.
func _other_hand() -> void:
	if not _owed or _station.in_use():
		return
	var ship := Pequod.of(self)
	if ship == null or ship.is_watched(global_position):
		return
	answer()


func answer() -> void:
	_owed = false
	theirs.append(randi_range(2, 12) if randf() < 0.7 else 0)
	if theirs.size() > ROWS:
		theirs = theirs.slice(-ROWS)
	for i: int in 5:
		held[i] = i < 3
		faces[i] = [6, 5, 4, 1, 1][i]
	var last := int(theirs[-1])
	if last > 0:
		faces[3] = clampi(last - 1, 1, 6)
		faces[4] = last - faces[3]
	_lay()
	_write()


func _write() -> void:
	_slate.text = "YOU"
	_other.text = "—" # Nobody signs the other column.
	for i: int in ROWS:
		_slate.text += "\n" + (str(int(mine[i])) if i < mine.size() else " ")
		_other.text += "\n" + (str(int(theirs[i])) if i < theirs.size() else " ")


func _column(x: float) -> Label3D:
	var made := words("", 0.018, Vector3(x, 0.0155, -0.03), Color("c9c7bb"))
	made.rotation.x = -PI / 2.0
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.visibility_range_end = 5.0
	return made


func capture() -> Dictionary:
	return {"mine": mine, "theirs": theirs, "owed": _owed}


func restore(state: Dictionary) -> void:
	mine = (state.get("mine", []) as Array).duplicate()
	theirs = (state.get("theirs", []) as Array).duplicate()
	_owed = bool(state.get("owed", false))
	_write()
