extends Prop
## The second try: the same furniture, two and a half times too large. The chair
## has books beside it to climb, and the bed has its own steps.
##
## The origin is the middle of the room on the plan, which is ORIGIN.

const ORIGIN := Vector2(-15.5, 8.5)
const TIMES := 2.45
const TABLE := Vector2(-17.75, 5.0)
const CHAIR := Vector2(-15.55, 5.0)
const BED := Vector2(-17.14, 12.02)
const TABLE_TOP := 0.74 * TIMES
const APRON := 0.648 * TIMES # The table's lowest point between its legs.
const BOOSTER := 0.47 * TIMES + 0.32
const GOLD := "#a88f58 r0.35 m1"
const PAPER := "#e6e8e0 r0.45"
const LEAN_SECONDS := 1.3

## The floor's own light is out, and the lamp is on instead.
var dark := false
var turning := false

var _rocker: Node3D
var _lever: Node3D
var _lamp: Node3D
var _lamp_light: OmniLight3D
var _floor: MeshInstance3D
var _unlit: ShaderMaterial
var _pear: Node3D
var _bites := 0
var _player_held: Player


func _ready() -> void:
	remember()
	_set_table()
	_set_chair()
	WhiteRoomCopy.bed(self, "Bed", _at(BED), 180.0, TIMES)
	WhiteRoomCopy.whole(self, "BedSteps", "wr_attempts_bed_steps", _at(Vector2(BED.x + 1.1 * TIMES, 11.7)), 90.0)
	WhiteRoomCopy.lying(self, "Lying", _at(BED, 0.62 * TIMES), 180.0, Vector2(1.9, 1.9) * TIMES, 1.55)
	var beside := Vector2(-13.85, 14.3)
	WhiteRoomCopy.whole(self, "Nightstand", "wr_nightstand", _at(beside), 180.0, TIMES)
	_lamp = WhiteRoomCopy.whole(self, "Lamp", "wr_lamp", _at(beside, 0.64 * TIMES), 180.0, TIMES, {"is_on": false})
	_lamp_light = lamp(_at(beside, 0.64 * TIMES + 1.0) + Vector3(0, 0, -0.5), Color("ffcf90"), 1.6, 9.0)
	WhiteRoomCopy.whole(self, "Picture", "hotel_painting", _at(Vector2(-19.84, 8.0), 1.95), 90.0, 1.0, {"work": "orion", "long": 2.6})
	_make_handle(_at(Vector2(-11.12, 7.35)))
	_make_switch(_at(Vector2(-11.12, 5.2)))
	for toy: Array in [["wr_attempts_wool", Vector2(-13.0, 6.4), 0.4], ["wr_attempts_die", Vector2(-13.6, 8.4), 0.21], ["wr_attempts_die", Vector2(-13.1, 8.0), 0.21]]:
		var made := WhiteRoomToy.new(toy[0], toy[2])
		made.home = _at(toy[1], float(toy[2]) + 0.02)
		made.within = Rect2(-19.8, 2.15, 8.7, 12.6)
		add_child(made)
	_floor = get_node_or_null(^"../../Rooms/AttemptTwo/Floor") as MeshInstance3D
	_show_dark()


## A place on the floor's plan, seen from here.
func _at(plan: Vector2, y := 0.0) -> Vector3:
	return Vector3(plan.x - ORIGIN.x, y, plan.y - ORIGIN.y)


func _set_table() -> void:
	var at := _at(TABLE)
	WhiteRoomCopy.looks(self, "wr_dining_table", at, 0.0, TIMES)
	var top := CylinderShape3D.new()
	top.radius = 0.61 * TIMES
	top.height = TABLE_TOP - APRON
	var shape := CollisionShape3D.new()
	shape.name = "TableTop"
	shape.shape = top
	shape.position = at + Vector3.UP * (TABLE_TOP + APRON) / 2.0
	add_child(shape)
	for i: int in 4:
		var angle := PI / 4.0 + i * PI / 2.0
		Blocks.add_shape(self, "TableLeg%d" % i, Vector3(0.12, APRON, 0.12), at + Vector3(cos(angle) * 0.5 * TIMES, APRON / 2.0, sin(angle) * 0.5 * TIMES))
	var edge := at + Vector3(0, TABLE_TOP, 0)
	WhiteRoomCopy.looks(self, "wr_attempts_big_spoon", edge + Vector3(1.05, 0, -0.72), -14.0)
	WhiteRoomCopy.looks(self, "wr_attempts_big_glass", edge + Vector3(0.86, 0, 0.62))
	_pear = WhiteRoomCopy.looks(self, "wr_attempts_big_pear", edge + Vector3(1.08, 0, 0.02), 35.0)
	handle("Lift the spoon", Vector3(0.16, 0.08, 0.6), edge + Vector3(1.05, 0.04, -0.72), func(_player: Player) -> void:
		sound("white_room_attempts_spoon", edge + Vector3(1.05, 0, -0.72), -5.0)
		Captions.say(self, "You get one end of it off the table."))
	handle("Ring the glass", Vector3(0.2, 0.5, 0.2), edge + Vector3(0.86, 0.25, 0.62), func(_player: Player) -> void:
		sound("white_room_attempts_glass", edge + Vector3(0.86, 0.4, 0.62), -3.0))
	handle("Bite the pear", Vector3(0.22, 0.3, 0.22), edge + Vector3(1.08, 0.15, 0.02), _bite)


func _set_chair() -> void:
	var at := _at(CHAIR)
	var chair := WhiteRoomCopy.whole(self, "Chair", "wr_dining_chair", at, -90.0, TIMES)
	if chair != null: # Its own seat is for somebody larger.
		for node: Node in chair.find_children("*", "Seat", true, false):
			node.free()
	WhiteRoomCopy.whole(self, "Climb", "wr_attempts_climb", at)
	var seat := Seat.new()
	seat.name = "Seat"
	seat.position = at + Vector3(0.05, BOOSTER, 0)
	seat.rotation.y = -PI / 2.0
	seat.size = Vector3(0.9, BOOSTER + 0.7, 0.9)
	seat.used.connect(func(_player: Player) -> void: Captions.say(self, "Your feet do not reach the floor."))
	add_child(seat)


func _bite(_player: Player) -> void:
	_bites += 1
	sound("bite", _pear.position, -3.0, 0.75)
	Captions.say(self, ["A small bite, of a large pear.", "It has the taste of something farther away.", "You could live on this for a week."][mini(_bites, 3) - 1])
	var skin := ball(0.028, _pear.position + Vector3(0.112 - 0.012 * (_bites % 3), 0.1 + 0.04 * (_bites % 4), 0.05 * ((_bites % 5) - 2) / 2.0), "#f2eccb r0.7")
	skin.scale = Vector3(0.5, 1, 1)


## A handle in the right place, for a door nobody could find room for.
func _make_handle(at: Vector3) -> void:
	var whole := pivot(at)
	whole.rotation.y = -PI / 2.0
	rounded(Vector3(0.26, 0.95, 0.04), 0.018, Vector3(0, 1.98, 0.02), PAPER, whole)
	rounded(Vector3(0.21, 0.9, 0.04), 0.018, Vector3(0, 1.98, 0.03), GOLD, whole)
	rounded(Vector3(0.07, 0.12, 0.05), 0.02, Vector3(0, 1.68, 0.03), "#22262a r0.6", whole) # The keyhole.
	_lever = pivot(Vector3(0, 2.12, 0.05), whole)
	part(Shapes.sphere(Vector3(0.17, 0.17, 0.08), Blocks.material(GOLD)), Vector3.ZERO, _lever)
	tube([Vector3(0, 0, 0), Vector3(0, 0, 0.12), Vector3(0.03, 0, 0.16), Vector3(0.1, 0.012, 0.17), Vector3(0.24, 0.01, 0.17), Vector3(0.34, -0.02, 0.17), Vector3(0.38, -0.05, 0.17)], 0.032, GOLD, _lever)
	ball(0.042, Vector3(0.38, -0.05, 0.17), GOLD, _lever)
	handle("Turn the handle, with both hands", Vector3(0.6, 0.5, 0.26), Vector3(0.12, 2.08, 0.13), _turn_handle, whole)


func _turn_handle(_player: Player) -> void:
	if turning:
		return
	turning = true
	sound("white_room_attempts_creak", _lever.global_position - global_position, -4.0)
	var going := create_tween().set_trans(Tween.TRANS_SINE)
	going.tween_property(_lever, ^"rotation:z", -0.6, 0.9)
	going.tween_callback(_work_small_door)
	going.tween_interval(0.3)
	going.tween_property(_lever, ^"rotation:z", 0.0, 0.7)
	going.tween_callback(func() -> void: turning = false)


## It is the handle of the door beside it, as nearly as they could manage.
func _work_small_door() -> void:
	var small := get_node_or_null(^"../../Walls/TwoToOne/OneToTwo") as Door
	if small == null:
		return
	if small.is_open:
		small.close()
		Captions.say(self, "The small door closes.")
	else:
		small.open()
		Captions.say(self, "The small door opens.")


func _make_switch(at: Vector3) -> void:
	var whole := pivot(at)
	whole.rotation.y = -PI / 2.0
	rounded(Vector3(0.72, 1.1, 0.05), 0.022, Vector3(0, 1.25, 0.025), PAPER, whole)
	rounded(Vector3(0.5, 0.84, 0.012), 0.005, Vector3(0, 1.25, 0.05), GOLD, whole)
	_rocker = pivot(Vector3(0, 1.25, 0.04), whole)
	rounded(Vector3(0.46, 0.8, 0.14), 0.03, Vector3.ZERO, "#f0f1ee r0.35", _rocker)
	for side: float in [-1.0, 1.0]:
		ball(0.035, Vector3(0, side * 0.63 + 1.25 - 0.0, 0.045), GOLD, whole).scale = Vector3(1, 1, 0.4)
	handle("Lean on the switch", Vector3(0.5, 0.84, 0.2), Vector3(0, 1.25, 0.1), _lean, whole)


func _lean(player: Player) -> void:
	if _player_held != null:
		return
	_player_held = player
	player.frozen = true
	sound("white_room_attempts_push", _rocker.global_position - global_position, -6.0)
	var goal := 0.13 * (1.0 if dark else -1.0)
	var push := create_tween()
	push.tween_property(_rocker, ^"rotation:x", _rocker.rotation.x * 0.25, LEAN_SECONDS * 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	push.tween_property(_rocker, ^"rotation:x", goal, LEAN_SECONDS * 0.08)
	push.tween_callback(func() -> void:
		sound("white_room_attempts_clunk", _rocker.global_position - global_position, 0.0)
		dark = not dark
		_show_dark()
		_let_go())


func _let_go() -> void:
	if is_instance_valid(_player_held):
		_player_held.frozen = false
	_player_held = null


func _show_dark() -> void:
	_rocker.rotation.x = -0.13 if dark else 0.13
	_lamp_light.visible = dark
	if _lamp != null and _lamp.has_method(&"turn"):
		_lamp.call(&"turn", dark)
	if _floor != null:
		if _unlit == null:
			_unlit = Blocks.material("white_room_floor").duplicate() as ShaderMaterial
			_unlit.set_shader_parameter(&"glow", 0.05)
			_unlit.set_shader_parameter(&"stars", 0.0)
		_floor.material_override = _unlit if dark else null
	var lights := get_node_or_null(^"../../Lights")
	if lights != null:
		for light: Node in lights.get_children():
			if light.name.begins_with("AttemptsTwo"):
				(light as Node3D).visible = not dark


func capture() -> Variant:
	return dark


func restore(state: Variant) -> void:
	dark = bool(state)
	_show_dark()


func _exit_tree() -> void:
	_let_go()
