class_name WhiteRoomTurned
extends Prop
## The third try, in which up and down were mixed up. The floor of light is
## overhead and everything stands on it, so the player walks on the ceiling.
##
## All of it hangs from `_inside`, which turns about the line through the middle of
## the room from west to east. The plate on the west wall is on that line. Turning
## the room rolls the camera about the same line, then puts everything the other
## way up and the camera level at the same moment, so nothing seems to jump. Only
## the doors stay as they were, and they are out of the picture.

const H := 3.75
const EYE := Vector3(-3.6, H / 2.0, 0)
const FIELD := 74.0
const GO_SECONDS := 1.7
const TURN_SECONDS := 7.0
const WHITE := "#e6e8e0 r0.45"
const GOLD := "#a88f58 r0.35 m1"
const GLASS := "#e6eef0 r0.05 a0.3"
const WINE := "#5a1420 r0.1"
const FLAME := "#ffd9a0 r0.6 g5"
const WICK := "#d8d4c8 r0.8"

const TABLE := Vector3(1.6, 0, -2.9)
const TABLE_TOP := 0.74
const CONSOLE := Vector3(5.68, 0, 1.7)
const CONSOLE_TOP := 0.885
const LIGHT_AT := Vector3(0.5, H, 0)
const GOBLET := Vector3(-0.2, 0, -0.17) # From the middle of the table.
const BOTTLE := Vector3(-0.38, 0, 0.06)
const POUR := 0.1 # Meters of wine in the glass.

## Id, kind, place, turn and more. Read as if the floor were underfoot.
const FURNITURE: Array[Array] = [
	["Table", "wr_dining_table", TABLE, 0.0],
	["Chair", "wr_dining_chair", Vector3(1.6, 0, -3.82), 0.0],
	["Sofa", "wr_sofa", Vector3(5.35, 0, -2.5), -90.0],
	["Armchair", "wr_armchair", Vector3(4.3, 0, -4.7), -20.0],
	["NightstandWest", "wr_nightstand", Vector3(0.7, 0, 5.62), 180.0],
	["NightstandEast", "wr_nightstand", Vector3(3.7, 0, 5.62), 180.0],
	["LampWest", "wr_lamp", Vector3(0.7, 0.64, 5.64), 180.0],
	["LampEast", "wr_lamp", Vector3(3.7, 0.64, 5.64), 180.0],
	["Console", "wr_console", CONSOLE, -90.0],
	["Niche", "wr_niche", Vector3(5.9, 0, 0.1), -90.0],
	["Bust", "library_bust", Vector3(5.72, 0.62, 0.1), -90.0],
	["Flowers", "wr_attempts_flowers", CONSOLE + Vector3(0, CONSOLE_TOP, 0.38), 0.0],
	["Dinner", "wr_attempts_dinner", TABLE + Vector3(0, TABLE_TOP, 0), 0.0],
	["Chandelier", "wr_attempts_chandelier", LIGHT_AT, 0.0],
	["Rose", "wr_attempts_rose", LIGHT_AT, 0.0],
	["CorniceEast", "wr_attempts_cornice_side", Vector3(5.9, H, 0), -90.0],
	["CorniceWest", "wr_attempts_cornice_side", Vector3(-5.85, H, 0), 90.0],
	["CorniceNorth1", "wr_attempts_cornice_mid", Vector3(-3.875, H, -5.9), 0.0],
	["CorniceNorth2", "wr_attempts_cornice_wide", Vector3(2.9, H, -5.9), 0.0],
	["CorniceSouth1", "wr_attempts_cornice_short", Vector3(-5.375, H, 5.9), 180.0],
	["CorniceSouth2", "wr_attempts_cornice_long", Vector3(1.4, H, 5.9), 180.0],
]
## Work, long side, place and turn.
const PICTURES: Array[Array] = [
	["harvesters", 1.15, Vector3(5.89, 1.78, -2.5), -90.0],
	["flowers", 0.8, Vector3(-5.84, 1.62, -3.1), 90.0],
	["aegean", 1.2, Vector3(2.4, 1.72, -5.89), 0.0],
	["moon_gazers", 0.9, Vector3(-5.84, 1.62, 3.1), 90.0],
]

## Raised frames on the walls: size, place and turn.
const PANELS: Array[Array] = [
	["wide", Vector3(5.89, 1.95, -2.5), -90.0], ["tall", Vector3(5.89, 1.95, 1.7), -90.0], ["tall", Vector3(5.89, 1.95, -4.9), -90.0], ["tall", Vector3(5.89, 1.95, 4.4), -90.0],
	["wide", Vector3(-5.84, 1.95, -3.1), 90.0], ["wide", Vector3(-5.84, 1.95, 3.1), 90.0],
	["wide", Vector3(2.4, 1.95, -5.89), 0.0], ["tall", Vector3(4.6, 1.95, -5.89), 0.0], ["slim", Vector3(0.5, 1.95, -5.89), 0.0], ["slim", Vector3(-2.5, 1.95, -5.89), 0.0],
	["wide", Vector3(2.2, 1.95, 5.89), 180.0], ["tall", Vector3(4.6, 1.95, 5.89), 180.0], ["slim", Vector3(-2.5, 1.95, 5.89), 180.0],
]

## The room is the right way up for the player.
var turned := false
var lit := false
var wine := 0.0
var book_open := false
var pouring := false

var _inside: Node3D
var _ground: Node3D
var _gaps: Array[Node3D] = []
var _station: PropStation
var _dial: Node3D
var _moving: Tween
var _rolling := false
var _angle := 0.0
var _bed: WhiteRoomLying
var _flames: Array[MeshInstance3D] = []
var _glow: OmniLight3D
var _finial: Interactable
var _bottle: Node3D
var _stream: MeshInstance3D
var _in_glass: MeshInstance3D
var _pear: Node3D
var _pear_busy := false
var _leaves: Array[Node3D] = []
var _book: Interactable
var _drink: Interactable


func _ready() -> void:
	remember()
	_inside = pivot(Vector3(0, H / 2.0, 0))
	_ground = pivot(Vector3(0, -H / 2.0, 0), _inside)
	for piece: Array in FURNITURE:
		WhiteRoomCopy.whole(_ground, piece[0], piece[1], piece[2], piece[3])
	for i: int in PICTURES.size():
		var hung: Array = PICTURES[i]
		WhiteRoomCopy.whole(_ground, "Picture%d" % (i + 1), "hotel_painting", hung[2], hung[3], 1.0, {"work": hung[0], "long": hung[1]})
	for one: Array in PANELS:
		WhiteRoomCopy.looks(_ground, "wr_attempts_panel_" + String(one[0]), one[1], one[2])
	for gap: Array in [[Vector3(-1, H, -5.9), 0.0], [Vector3(-4, H, 5.9), 180.0]]: # Where the doors are now.
		_gaps.append(WhiteRoomCopy.whole(_ground, "CorniceGap%d" % _gaps.size(), "wr_attempts_cornice_gap", gap[0], gap[1]))
	WhiteRoomCopy.bed(_ground, "Bed", Vector3(2.2, 0, 4.72), 180.0)
	_bed = WhiteRoomCopy.lying(self, "Lying", Vector3(2.2, 0.62, 4.72), 180.0, Vector2(2.0, 2.0), 0.7)
	for side: float in [-1.0, 1.0]: # A molding on the ceiling, low enough to step over.
		rounded(Vector3(9.0, 0.05, 0.1), 0.02, Vector3(0, H - 0.02, side * 4.45), WHITE, _ground)
		rounded(Vector3(0.1, 0.05, 9.0), 0.02, Vector3(side * 4.45, H - 0.02, 0), WHITE, _ground)
	_make_plate()
	_make_flames()
	_make_wine()
	_make_book()
	_pear = WhiteRoomCopy.looks(_ground, "wr_attempts_big_pear", _pear_home(), 30.0, 0.4)
	handle("Take the pear", Vector3(0.12, 0.13, 0.12), _pear_home() + Vector3(0, 0.06, 0), _take_pear, _ground)
	_arrange()


## Everything the right way for how the room is now.
func _arrange() -> void:
	_inside.basis = Basis.IDENTITY if turned else Basis(Vector3.RIGHT, PI)
	_dial.rotation.z = 0.0 if turned else PI
	for gap: Node3D in _gaps:
		if gap != null:
			gap.visible = turned
			(gap as CollisionObject3D).collision_layer = 1 if turned else 0
	for node: Node in _ground.find_children("*", "Seat", true, false): # Nobody can sit up there.
		(node as Seat).collision_layer = Seat.SEAT_LAYER if turned else 0
	_bed.collision_layer = Interactable.LAYER if turned else 0
	_station.prompt = "Turn it back over" if turned else "Turn it over"
	var light := get_node_or_null(^"../../Rooms/AttemptThree/Floor") as MeshInstance3D
	var plain := get_node_or_null(^"../../Rooms/AttemptThree/Ceiling") as MeshInstance3D
	if light != null and plain != null:
		light.material_override = Blocks.material("white_room_floor") if turned else null
		plain.material_override = Blocks.material("#e6e8e0 r0.5") if turned else null


func _make_plate() -> void:
	var at := Vector3(-5.85, H / 2.0, 0)
	_station = station("Turn it over", "", Vector3(0.62, 0.62, 0.16), at, at + Vector3(1, 0, 0), at + Vector3(2, 0, 0))
	# It faces the room, so that its own front is where people stand.
	var view := _station.view.global_transform
	_station.rotation.y = PI / 2.0
	_station.view.global_transform = view
	_station.used.connect(_begin_turn)
	_station.finished.connect(_end_turn)
	var plate := pivot(at)
	plate.rotation.y = PI / 2.0
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.31, 0), Vector2(0.31, 0.012), Vector2(0.28, 0.03), Vector2(0.265, 0.022), Vector2(0, 0.022)]), Blocks.material(WHITE), 48), Vector3.ZERO, plate).rotation.x = PI / 2.0
	for i: int in 24:
		var tick := box(Vector3(0.005, 0.03 if i % 6 == 0 else 0.016, 0.004), Vector3(sin(TAU * i / 24.0) * 0.24, cos(TAU * i / 24.0) * 0.24, 0.023), GOLD, plate)
		tick.rotation.z = -TAU * i / 24.0
	_dial = pivot(Vector3(0, 0, 0.022), plate)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.02), Vector2(0.185, 0.026), Vector2(0.18, 0.012), Vector2(0, 0.012)]), Blocks.material(GOLD), 40), Vector3.ZERO, _dial).rotation.x = PI / 2.0
	# A very small room: its floor, a table, a chair and a lamp.
	var small := "#f0f1ea r0.5"
	box(Vector3(0.24, 0.01, 0.014), Vector3(0, -0.075, 0.018), "#f4fbff r0.5 g1.2", _dial)
	box(Vector3(0.075, 0.008, 0.014), Vector3(-0.025, -0.022, 0.018), small, _dial)
	for x: float in [-0.055, 0.005, 0.045, 0.078]:
		box(Vector3(0.006, 0.045 if x < 0.02 else 0.026, 0.012), Vector3(x, -0.047 if x < 0.02 else -0.057, 0.018), small, _dial)
	box(Vector3(0.04, 0.007, 0.014), Vector3(0.0615, -0.042, 0.018), small, _dial)
	box(Vector3(0.006, 0.05, 0.014), Vector3(0.078, -0.018, 0.018), small, _dial)
	box(Vector3(0.003, 0.06, 0.006), Vector3(-0.02, 0.095, 0.018), small, _dial)
	ball(0.014, Vector3(-0.02, 0.06, 0.018), "#ffd9a0 r0.6 g1.5", _dial)
	for side: float in [-1.0, 1.0]: # Something to hold it by.
		ball(0.026, Vector3(side * 0.155, 0, 0.034), GOLD, _dial)


## The camera leaves the player, stands on the line, and rolls.
func _begin_turn(player: Player) -> void:
	_rolling = false
	_angle = 0.0
	_station.field_of_view = FIELD
	var from := player.camera.global_transform
	_station.aim(from)
	var to := Transform3D(Basis.looking_at(Vector3.RIGHT), to_global(EYE))
	_moving = create_tween()
	_moving.tween_method(func(share: float) -> void: _station.aim(from.interpolate_with(to, share)), 0.0, 1.0, GO_SECONDS).set_trans(Tween.TRANS_SINE)
	_moving.tween_callback(func() -> void:
		_rolling = true
		sound("white_room_attempts_turn", Vector3(0, H / 2.0, 0), 0.0))
	_moving.tween_method(_roll, 0.0, PI, TURN_SECONDS).set_trans(Tween.TRANS_SINE)
	_moving.tween_callback(func() -> void:
		_roll(0.0)
		_swap()
		sound("white_room_attempts_settle", Vector3(1, 0.5, 0), -2.0))
	_moving.tween_interval(0.5)
	_moving.tween_callback(_station.leave)


func _roll(angle: float) -> void:
	_angle = angle
	var level := Basis.looking_at(Vector3.RIGHT)
	_station.aim(Transform3D(Basis(Vector3.RIGHT, angle) * level, to_global(EYE)))
	if angle > 0.0:
		_dial.rotation.z = (0.0 if turned else PI) + angle


func _swap() -> void:
	_rolling = false
	turned = not turned
	_arrange()
	fact("white_room_turned")
	Captions.say(self, "There. Nothing was wrong with it." if turned else "And back. The bed is out of reach again.", 4.0)


## Walking away early finishes the turn, so nobody stands on half a room.
func _end_turn() -> void:
	if _moving != null and _moving.is_valid():
		_moving.kill()
	_moving = null
	if _rolling:
		_swap()
	elif _angle == 0.0 and _station.view.global_position.distance_to(to_global(EYE)) > 0.05:
		return # Never got there.
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and is_inside_tree():
		player.place(to_global(Vector3(EYE.x, 0.02, EYE.z)), -PI / 2.0, 0.0)


func _make_flames() -> void:
	for i: int in 8:
		var way := Vector3(sin(PI * i / 4.0), 0, cos(PI * i / 4.0))
		_flames.append(part(Shapes.sphere(Vector3(0.018, 0.05, 0.018), Blocks.material(WICK), 10), LIGHT_AT + way * 0.5 + Vector3(0, -0.438, 0), _ground))
	for side: float in [-1.0, 1.0]:
		_flames.append(part(Shapes.sphere(Vector3(0.014, 0.036, 0.014), Blocks.material(WICK), 10), TABLE + Vector3(side * 0.22, TABLE_TOP + 0.342, 0.26), _ground))
	_glow = lamp(LIGHT_AT + Vector3(0, -0.85, 0), Color("ffcf94"), 1.0, 5.5, _ground)
	handle("Touch the crystals", Vector3(1.06, 0.5, 1.06), LIGHT_AT + Vector3(0, -0.55, 0), _chime, _ground)
	_finial = handle("", Vector3(0.3, 0.26, 0.3), LIGHT_AT + Vector3(0, -0.94, 0), func(_player: Player) -> void:
		lit = not lit
		sound("switch", _finial.global_position - global_position, -12.0, 1.2)
		_show_flames(), _ground)
	_show_flames()


func _show_flames() -> void:
	for flame: MeshInstance3D in _flames:
		flame.material_override = Blocks.material(FLAME if lit else WICK)
	_glow.visible = lit
	_finial.prompt = "Put out the candles" if lit else "Light the candles"


func _chime(_player: Player) -> void:
	sound("white_room_attempts_chime_%d" % randi_range(1, 3), to_local(_ground.to_global(LIGHT_AT + Vector3(0, -0.6, 0))), -4.0, randf_range(0.94, 1.06))
	var hung := _ground.get_node_or_null(^"Chandelier/Model") as Node3D
	if hung != null:
		var sway := create_tween().set_trans(Tween.TRANS_SINE)
		for tilt: float in [0.02, -0.015, 0.009, -0.004, 0.0]:
			sway.tween_property(hung, ^"rotation:z", tilt, 0.32)


func _on_table(at: Vector3) -> Vector3:
	return TABLE + Vector3(0, TABLE_TOP, 0) + at


func _make_wine() -> void:
	lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.034, 0.003), Vector2(0.006, 0.008), Vector2(0.004, 0.09), Vector2(0.012, 0.1), Vector2(0.033, 0.13), Vector2(0.036, 0.16), Vector2(0.03, 0.2),
		Vector2(0.028, 0.2), Vector2(0.034, 0.16), Vector2(0.031, 0.132), Vector2(0.01, 0.104), Vector2(0, 0.102)], _on_table(GOBLET), GLASS, _ground)
	_in_glass = lathe([Vector2(0, 0), Vector2(0.009, 0.003), Vector2(0.028, 0.026), Vector2(0.032, 0.045), Vector2(0, 0.045)], _on_table(GOBLET + Vector3(0, 0.105, 0)), WINE, _ground)
	_bottle = pivot(_on_table(BOTTLE), _ground)
	lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.004), Vector2(0.038, 0.17), Vector2(0.03, 0.2), Vector2(0.014, 0.235), Vector2(0.0125, 0.29), Vector2(0.0155, 0.292), Vector2(0.0155, 0.303), Vector2(0, 0.303)],
		Vector3.ZERO, "#1c2a1c r0.12", _bottle)
	lathe([Vector2(0.0385, 0), Vector2(0.0386, 0.001), Vector2(0.0386, 0.08), Vector2(0.0385, 0.081)], Vector3(0, 0.06, 0), "#e9e4d2 r0.8", _bottle)
	_stream = cylinder(0.0025, 1.0, Vector3.ZERO, WINE, _ground)
	_stream.visible = false
	handle("Pour the wine", Vector3(0.1, 0.32, 0.1), _on_table(BOTTLE + Vector3(0, 0.16, 0)), _pour, _ground)
	_drink = handle("Drink the wine", Vector3(0.1, 0.22, 0.1), _on_table(GOBLET + Vector3(0, 0.11, 0)), _sip, _ground)
	_show_wine()


func _show_wine() -> void:
	_in_glass.visible = wine > 0.02
	_in_glass.scale = Vector3(lerpf(0.55, 1.0, wine), maxf(wine, 0.02), lerpf(0.55, 1.0, wine))
	_drink.collision_layer = Interactable.LAYER if wine > 0.5 and not pouring else 0


## The bottle tips over the glass. Which way the wine falls depends on the room.
func _pour(_player: Player) -> void:
	if pouring:
		return
	if wine > 0.5:
		Captions.say(self, "The glass is full, as far as it can tell.")
		return
	pouring = true
	var way := (GOBLET - BOTTLE).normalized()
	var tipped := Basis(Vector3.UP.cross(way).normalized(), 1.95)
	var mouth := _on_table(GOBLET + Vector3(0, 0.25, 0))
	var there := Transform3D(tipped, mouth - tipped * Vector3(0, 0.3, 0))
	var home := Transform3D(Basis.IDENTITY, _on_table(BOTTLE))
	var above := Transform3D(Basis.IDENTITY.slerp(tipped, 0.25), home.origin.lerp(there.origin, 0.4) + Vector3(0, 0.12, 0))
	var going := create_tween().set_trans(Tween.TRANS_SINE)
	going.tween_property(_bottle, ^"transform", above, 0.6)
	going.tween_property(_bottle, ^"transform", there, 0.7)
	going.tween_callback(func() -> void:
		_stream.visible = true
		sound("white_room_attempts_pour", to_local(_ground.to_global(mouth)), -4.0)
		if not turned:
			Captions.say(self, "The wine falls up into the glass."))
	going.tween_method(func(share: float) -> void:
		wine = share
		_show_wine()
		var low := _on_table(GOBLET + Vector3(0, 0.107 + 0.045 * share, 0))
		_stream.position = (low + mouth) / 2.0
		_stream.scale = Vector3(1, mouth.distance_to(low), 1), 0.02, 1.0, 1.9).set_trans(Tween.TRANS_LINEAR)
	going.tween_callback(func() -> void: _stream.visible = false)
	going.tween_property(_bottle, ^"transform", above, 0.6)
	going.tween_property(_bottle, ^"transform", home, 0.7)
	going.tween_callback(func() -> void:
		pouring = false
		_show_wine())


func _sip(_player: Player) -> void:
	sound("white_room_attempts_sip", to_local(_drink.global_position), -4.0)
	wine = 0.0
	_show_wine()
	Captions.say(self, "It tastes the same this way up." if turned else "You drink it upward. It takes some thought.")
	fact("white_room_wine")


func _pear_home() -> Vector3:
	return _on_table(Vector3(0.0, 0, 0.12))


## In the room as it was made, it is the player who pulls the pear down, and the
## room that wants it back.
func _take_pear(_player: Player) -> void:
	if _pear_busy:
		return
	_pear_busy = true
	var home := _pear_home()
	var move := create_tween()
	move.tween_property(_pear, ^"position", home + Vector3(0, 0.5 if not turned else 0.3, -0.05), 0.5).set_trans(Tween.TRANS_SINE)
	move.tween_interval(0.7)
	if turned:
		move.tween_callback(func() -> void:
			sound("bite", to_local(_pear.global_position), -4.0, 1.0)
			Captions.say(self, "It is a very good pear, now that it stays put."))
		move.tween_interval(0.5)
		move.tween_property(_pear, ^"position", home, 0.5).set_trans(Tween.TRANS_SINE)
	else:
		move.tween_property(_pear, ^"position", home, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		move.tween_callback(func() -> void:
			sound("white_room_attempts_place", to_local(_pear.global_position), -6.0, 1.4)
			Captions.say(self, "You let go, and it falls back up."))
		move.tween_property(_pear, ^"position", home + Vector3(0, 0.06, 0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		move.tween_property(_pear, ^"position", home, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	move.tween_callback(func() -> void: _pear_busy = false)


## A book lying shut near the end of the console. Its leaves are hinged at the back.
func _make_book() -> void:
	var shut := pivot(CONSOLE + Vector3(0, CONSOLE_TOP + 0.004, -0.3), _ground)
	shut.rotation.y = -PI / 2.0 + 0.12
	rounded(Vector3(0.15, 0.006, 0.21), 0.002, Vector3(0.075, 0.003, 0), "#7a3f38 r0.7", shut)
	box(Vector3(0.14, 0.012, 0.2), Vector3(0.072, 0.012, 0), "#ece7d8 r0.9", shut)
	for i: int in 7:
		var leaf := pivot(Vector3(0, 0.019 + 0.0016 * i, 0), shut)
		var last := i == 6
		if last:
			rounded(Vector3(0.15, 0.005, 0.21), 0.002, Vector3(0.075, 0.004, 0), "#7a3f38 r0.7", leaf)
		else:
			box(Vector3(0.14, 0.0012, 0.2), Vector3(0.072, 0, 0), "#ece7d8 r0.9", leaf)
		if i == 0: # Its underside shows once it has turned over.
			var left := words("61", 0.016, Vector3(0.07, -0.001, 0.085), Color("2a2622"), "serif", leaf)
			left.rotation = Vector3(PI / 2.0, 0, PI)
		_leaves.append(leaf)
	var text := words("Every page here\nis page 61.\n\nIt was the one\nthat lay open.", 0.0135, Vector3(0.072, 0.0185, -0.01), Color("2a2622"), "serif", shut)
	text.rotation.x = -PI / 2.0
	_book = handle("", Vector3(0.34, 0.09, 0.24), Vector3(0, 0.03, 0), func(_player: Player) -> void: _open_book(not book_open), shut)
	_open_book(false, true)


func _open_book(now: bool, instant := false) -> void:
	book_open = now
	_book.prompt = "Shut the book" if now else "Let the book fall open"
	for i: int in _leaves.size():
		var angle := PI - 0.01 * (6 - i) if now else 0.0
		if instant:
			_leaves[i].rotation.z = angle
		else:
			create_tween().tween_property(_leaves[i], ^"rotation:z", angle, 0.55).set_delay((6 - i if now else i) * 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not instant:
		sound("white_room_attempts_pages", to_local(_book.global_position), -4.0)
		if now and not turned:
			Captions.say(self, "Its pages fall open, upward.")


func capture() -> Variant:
	return {"turned": turned, "lit": lit, "wine": wine > 0.5, "book": book_open}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	turned = bool(was.get("turned", false))
	lit = bool(was.get("lit", false))
	wine = 1.0 if was.get("wine", false) else 0.0
	_arrange()
	_show_flames()
	_show_wine()
	_open_book(bool(was.get("book", false)), true)
