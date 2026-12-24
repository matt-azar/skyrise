class_name MobyChapelPulpit
extends Prop
## The pulpit, "in the likeness of a ship's bluff bows". It stands against a wall
## at z = 0 with its stem toward +Z, and the side ladder hangs on the -X side.
##
## W and S climb the ladder, hand over hand. From inside, the ladder can be dragged
## up step by step. Whoever is inside can always let it down again.

const DECK := 2.3 # The height of the floor inside.
const SILL := Vector3(-1.16, DECK, 0.60) # Where the ladder hangs from.
const RUNGS := 8
const STEP := 0.285
const HAULS := 4 # Pulls it takes to bring the ladder in.
const PACE := 0.21 # Share of the climb in a second.
const FOOT := Vector3(-1.62, 0.02, 0.60)
const INSIDE := Vector3(0.0, DECK + 0.02, 1.0)
const MAN_ROPE := "#7c2620 r0.95"
const CLOTH_ROPE := "#a59a80 r1"
const MAHOGANY := "#4e2517 r0.42"

var hauled := 0 ## Pulls made so far. At HAULS the whole ladder is within.
var service: MobyChapelService

var _ladder: Node3D
var _rungs: Array[Node3D] = []
var _ropes: Node3D
var _heap: Array[Node3D] = []
var _climb: PropStation
var _descend: Interactable
var _haul: Interactable
var _lower: Interactable
var _up := 0.0 # Share of the climb, from the floor to the deck.
var _yaw := 0.0
var _pitch := 0.0
var _last_rung := 0
var _look: Timer
var _drinks := 0


func _ready() -> void:
	remember()
	_build_ladder()
	_build_climb()
	service = MobyChapelService.new()
	service.name = "Service"
	service.position = Vector3(0, DECK + 1.5, 1.7)
	add_child(service)
	service.settle(global_position.y)
	# What he preaches from, on the rail beside the book.
	var notes := pivot(Vector3(0.48, 3.312, 2.03))
	notes.rotation.y = -0.45
	for i: int in 3:
		box(Vector3(0.17, 0.002, 0.23), Vector3(0.006 * i, 0.002 * i, 0.004 * i), "#d8caa6 r0.9", notes).rotation.y = 0.05 * i
	words("JONAH.\nTwo strands.\nDo not shout\nuntil the billow.", 0.021, Vector3(0.012, 0.0075, 0.0), Color("2c2a33"), "hand", notes).rotation.x = -PI / 2.0
	handle("Preach", Vector3(0.26, 0.12, 0.3), Vector3(0.48, 3.36, 2.03), func(player: Player) -> void: service.ask(player))
	_build_water()
	_look = Timer.new()
	_look.wait_time = 1.5
	_look.timeout.connect(_let_down_if_left)
	add_child(_look)
	_show_ladder()
	set_process(false)


# --- The ladder --------------------------------------------------------------------

func _build_ladder() -> void:
	_ladder = pivot(SILL)
	var round_mesh := Shapes.tube(PackedVector3Array([Vector3(0, 0, -0.23), Vector3(0, 0, 0.23)]), 0.021, Blocks.material(MAHOGANY), 10)
	for i: int in RUNGS:
		var rung := pivot(Vector3(0, -0.08 - i * STEP, 0), _ladder)
		part(round_mesh, Vector3.ZERO, rung)
		_rungs.append(rung)
	_ropes = pivot(Vector3.ZERO, _ladder)
	for side: float in [-0.185, 0.185]:
		var rope: Array[Vector3] = [Vector3(0.10, 0.03, side)]
		for i: int in RUNGS: # A joint at every round
			rope.append(Vector3(0.012 if i % 2 == 0 else -0.012, -0.08 - i * STEP, side))
		rope.append(Vector3(0, -0.08 - RUNGS * STEP + 0.17, side))
		tube(rope, 0.014, CLOTH_ROPE, _ropes)
	# The heap on the deck once it is in.
	for i: int in RUNGS:
		var piece := pivot(Vector3(-0.62 + 0.05 * sin(i * 2.4), DECK + 0.03 + 0.028 * i, 0.55 + 0.04 * cos(i * 1.7)))
		piece.rotation.y = 0.35 * sin(i * 1.9)
		part(round_mesh, Vector3.ZERO, piece)
		_heap.append(piece)
	# "A handsome pair of red worsted man-ropes", with their knobs.
	for side: float in [-1.0, 1.0]:
		var z := 0.60 + side * 0.335
		tube([Vector3(-1.05, 3.46, z), Vector3(-1.13, 3.42, z), Vector3(-1.19, 3.2, z), Vector3(-1.2, 2.6, z + side * 0.01), Vector3(-1.22, 1.6, z + side * 0.015), Vector3(-1.2, 0.86, z)], 0.015, MAN_ROPE)
		lathe([Vector2(0, 0), Vector2(0.018, 0.004), Vector2(0.036, 0.03), Vector2(0.038, 0.05), Vector2(0.028, 0.075), Vector2(0.018, 0.085), Vector2(0.026, 0.1), Vector2(0.015, 0.115), Vector2(0, 0.115)], Vector3(-1.2, 0.76, z), MAN_ROPE)


func _build_climb() -> void:
	_climb = station("Climb the ladder", "[W] [S]  Hand over hand", Vector3(0.36, 2.2, 0.7), Vector3(-1.22, 1.15, 0.60), Vector3.ZERO, Vector3.FORWARD)
	_climb.began.connect(_on_began)
	_climb.finished.connect(_on_finished)
	_climb.pressed.connect(_on_pressed)
	_descend = handle("Climb down", Vector3(0.2, 0.7, 0.62), Vector3(-0.98, 2.95, 0.60), func(player: Player) -> void: _climb.use(player))
	_haul = handle("Drag up the ladder", Vector3(0.36, 0.3, 0.62), Vector3(-0.84, 2.42, 0.60), func(_player: Player) -> void: _pull())
	_lower = handle("Let the ladder down", Vector3(0.7, 0.4, 0.7), Vector3(-0.62, 2.5, 0.58), func(_player: Player) -> void: let_down())


func is_inside(player: Player) -> bool:
	var at := to_local(player.global_position)
	return absf(at.x) < 1.2 and at.z > -0.2 and at.z < 2.5 and at.y > DECK - 0.4


func _pull() -> void:
	if hauled >= HAULS:
		return
	hauled += 1
	sound("moby_chapel_haul", SILL, -4.0, 0.92 + hauled * 0.04)
	_show_ladder()
	if hauled < HAULS:
		var jerk := create_tween()
		_ladder.position.y = SILL.y + (hauled - 1) * RUNGS * STEP / HAULS
		jerk.tween_property(_ladder, ^"position:y", SILL.y + hauled * RUNGS * STEP / HAULS, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		Captions.say(self, "“...till the whole was deposited within, leaving him impregnable in his little Quebec.”", 6.0)
		_look.start()


func let_down() -> void:
	if hauled == 0:
		return
	hauled = 0
	sound("moby_chapel_ladder_down", SILL, -2.0)
	_show_ladder()
	_look.stop()
	var fall := create_tween()
	_ladder.position.y = SILL.y + 1.6
	fall.tween_property(_ladder, ^"position:y", SILL.y, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Nobody can shut the pulpit from outside by leaving it in some other way.
func _let_down_if_left() -> void:
	var player := service.visitor()
	if player == null or not is_inside(player):
		let_down()


func _show_ladder() -> void:
	var within := hauled * RUNGS / HAULS
	_ladder.position.y = SILL.y + hauled * RUNGS * STEP / HAULS
	for i: int in RUNGS:
		_rungs[i].visible = i >= within
		_heap[i].visible = i < within
	_ropes.visible = hauled == 0
	_climb.enabled = hauled == 0
	_descend.enabled = hauled == 0
	_haul.enabled = hauled < HAULS
	_lower.enabled = hauled == HAULS
	_haul.prompt = "Drag up the ladder" if hauled == 0 else "Drag it up, step by step"


# --- Climbing it -------------------------------------------------------------------------

func _on_began() -> void:
	_up = 1.0 if is_inside(_climb.player) else 0.0
	_last_rung = roundi(_up * RUNGS)
	_yaw = -PI / 2.0 # Facing the ladder, and then "cast a look upwards".
	_pitch = 0.45 if _up < 0.5 else -0.7
	_see()
	set_process(true)


func _on_finished() -> void:
	set_process(false)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)


func _turn(by: Vector2) -> void:
	_yaw = wrapf(_yaw + by.x, -PI, PI)
	_pitch = clampf(_pitch + by.y, -1.3, 1.3)


func _process(delta: float) -> void:
	if not _climb.in_use():
		return
	_turn(Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up") * Player.STICK_RADIANS * delta)
	climb(-_climb.stick().y * PACE * delta)


## Goes up by a share of the whole climb, or down.
func climb(by: float) -> void:
	_up = clampf(_up + by, 0.0, 1.0)
	var rung := roundi(_up * RUNGS)
	if rung != _last_rung:
		_last_rung = rung
		sound("moby_chapel_rung", Vector3(-1.2, _up * DECK + 0.4, 0.6), -7.0, randf_range(0.92, 1.1))
		_ladder.rotation.x = 0.02 if rung % 2 == 0 else -0.02
	_see()
	if by > 0.0 and _up >= 1.0:
		_step_off(INSIDE, Vector3(0, 0, 1))
	elif by < 0.0 and _up <= 0.0:
		_step_off(FOOT, Vector3(1, 0, 0))


## Sets the player down looking out over the pews, or at the ladder they came down.
func _step_off(at: Vector3, facing: Vector3) -> void:
	var player := _climb.player
	_climb.leave()
	var way := global_basis * facing
	player.place(to_global(at), atan2(-way.x, -way.z), -0.12)


## The eyes go up by jerks, a hand at a time, and in over the sill at the end.
func _see() -> void:
	var step := _up * RUNGS
	var jerk := (floorf(step) + smoothstep(0.1, 0.75, step - floorf(step))) / RUNGS
	var eye := Vector3(-1.66, 1.6 + jerk * (DECK + 0.15), 0.60 + 0.035 * sin(step * PI))
	eye = eye.lerp(Vector3(-0.75, DECK + 1.67, 0.75), smoothstep(0.86, 1.0, _up))
	_climb.view.global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, 0.02 * sin(step * PI))), eye)


# --- Water ----------------------------------------------------------------------------------

func _build_water() -> void:
	var at := Vector3(0.88, DECK + 0.725, 1.02)
	lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.075, 0.04), Vector2(0.078, 0.09), Vector2(0.05, 0.15), Vector2(0.042, 0.18), Vector2(0.052, 0.21), Vector2(0.047, 0.21), Vector2(0.036, 0.18), Vector2(0, 0.17)], at, "#cfc7b4 r0.35")
	tube([at + Vector3(0, 0.18, -0.045), at + Vector3(0, 0.185, -0.10), at + Vector3(0, 0.13, -0.115), at + Vector3(0, 0.07, -0.075)], 0.009, "#cfc7b4 r0.35")
	var cup := lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.036, 0.075), Vector2(0.033, 0.075), Vector2(0.028, 0.01), Vector2(0, 0.01)], at + Vector3(-0.02, 0, 0.2), "#7d7f80 r0.45 m0.8")
	handle("Drink", Vector3(0.2, 0.26, 0.4), at + Vector3(0, 0.12, 0.08), func(_player: Player) -> void:
		_drinks += 1
		sound("moby_chapel_pour", at, -6.0)
		var lift := create_tween()
		lift.tween_property(cup, ^"position:y", at.y + 0.16, 0.5).set_delay(0.9)
		lift.tween_property(cup, ^"position:y", at.y, 0.4).set_delay(0.5)
		Captions.say(self, "“...with a perennial well of water within the walls.”" if _drinks == 1
				else "The jug is as full as it was."))


func capture() -> Variant:
	return {"heard": service.heard.keys()}


func restore(state: Variant) -> void:
	for id: Variant in (state as Dictionary).get("heard", []):
		service.heard[String(id)] = true
