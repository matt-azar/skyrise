class_name HauntedTeaParty
extends HauntedNursery
## Five at tea, and a chair with your name on the card. One of the dolls has
## your place, and gives it up if asked. The cups empty while nobody looks.
## Your chair is at +Z, facing the table.

const HIGH := 0.6
const WIDE := 0.58
const SEATS: Array[float] = [1.3, 2.35, -2.35, -1.3]
const LOOKS: Array[Dictionary] = [
	{"face": "pale", "hair": "ringlets", "hair_color": "d8c088", "dress": "2f4a6a", "print": "stripe", "eyes": "gray", "bow": "2f4a6a"},
	{"face": "smile", "hair": "bun", "hair_color": "4a2c1c", "dress": "e0d0b0", "print": "sprig", "eyes": "brown"},
	{"face": "dark", "hair": "braids", "hair_color": "16110e", "dress": "7a2f3c", "print": "check", "eyes": "brown", "bow": "d8c4c4"},
	{"face": "crack", "hair": "fringe", "hair_color": "8a4422", "dress": "26262e", "print": "plain", "eyes": "green", "bonnet": true},
]
const YOURS := {"face": "rose", "hair": "bob", "hair_color": "4a2c1c", "dress": "5a3a5e", "print": "plain", "eyes": "blue"}
const STOOL := Vector3(1.65, 0, 1.45)

var is_moved := false

var _guests: Array[HauntedDoll] = []
var _usurper: HauntedDoll
var _tea: Array[MeshInstance3D] = []
var _full: Array[bool] = []
var _seat: Seat
var _ask: Interactable
var _drink: Interactable
var _pot: Node3D
var _pouring := false
var _cups := 0
var _talk := 0


func _ready() -> void:
	var root := pivot(Vector3.ZERO)
	_lay(root)
	for i: int in SEATS.size():
		var out := Vector3(sin(SEATS[i]), 0, cos(SEATS[i]))
		_chair(out * 0.86, SEATS[i] + PI, 0.42, 0.72, root)
		_guests.append(_doll(LOOKS[i], out * 0.84 + Vector3(0, 0.46, 0), SEATS[i] + PI))
	_chair(Vector3(0, 0, 0.98), PI, 0.45, 1.0, root)
	cylinder(0.17, 0.42, STOOL + Vector3(0, 0.21, 0), "haunted_velvet_plum", root)
	cylinder(0.18, 0.03, STOOL + Vector3(0, 0.02, 0), "haunted_wood", root)
	fuse(root)
	_usurper = _doll(YOURS, Vector3.ZERO, 0.0)
	_seat = Seat.new()
	_seat.name = "Seat1"
	_seat.prompt = "Sit in your place"
	_seat.position = Vector3(0, 0.45, 0.98)
	_seat.rotation.y = PI
	_seat.size = Vector3(0.5, 1.0, 0.5)
	add_child(_seat)
	_ask = handle("Ask her to move", Vector3(0.36, 0.62, 0.3), Vector3(0, 0.78, 0.96), func(_by: Player) -> void:
		sound(N + "mama", Vector3(0, 0.8, 0.9), -12.0)
		say("She looks at you, then at the card. She goes.")
		_seat_her(true))
	_drink = handle("Drink your tea", Vector3(0.12, 0.1, 0.12), _cup_at(4) + Vector3(0, 0.05, 0), _sip)
	handle("Pour the tea", Vector3(0.26, 0.2, 0.18), Vector3(0, HIGH + 0.1, 0), func(_by: Player) -> void: pour())
	_seat_her(false)
	HauntedHouse.behind_back(self, 3.5, Vector3(0, HIGH + 0.1, 0), _unwatched)
	set_process(true)


func _process(_delta: float) -> void:
	if away() > 9.0:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or is_watched(Vector3(0, HIGH + 0.25, 0)):
		return
	var there := house()
	if there != null and there.is_at_peace():
		return
	for doll: HauntedDoll in _guests + ([_usurper] as Array[HauntedDoll]):
		doll.look_toward(camera.global_position)


func pour() -> void:
	if _pouring:
		return
	_pouring = true
	var there := house()
	if there != null:
		there.tell(&"tea")
	create_tween().tween_property(_pot, ^"position:y", HIGH + 0.16, 0.4).set_trans(Tween.TRANS_SINE)
	for i: int in _tea.size():
		if _full[i]:
			continue
		var at := _cup_at(i)
		var way := Vector3(at.x, 0, at.z).normalized()
		var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_pot, ^"position", Vector3(at.x, HIGH + 0.15, at.z) - way * 0.17, 0.4)
		tween.tween_property(_pot, ^"rotation", Vector3(0, atan2(way.x, way.z) - PI / 2.0, -0.55), 0.4)
		if not await pause(0.45):
			return
		sound("hotel_pour", at, -18.0, 1.4)
		_fill(i, true)
		if not await pause(0.7):
			return
	var home := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	home.tween_property(_pot, ^"position", Vector3(0, HIGH + 0.005, 0), 0.6)
	home.tween_property(_pot, ^"rotation", Vector3(0, 0.6, 0), 0.6)
	_cups += 1
	_pouring = false
	if _cups == 1:
		say("Hot. You did not see anybody boil a kettle.")


func _sip(_by: Player) -> void:
	if not _full[4]:
		say("Empty. There is a lip print, very small.")
		return
	sound("slurp", _cup_at(4), -14.0, 1.2)
	_fill(4, false)
	say(["Peppermint, and dust.", "Sweet. Somebody remembered how you take it.", "Lavender. The dolls wait for you to finish."][_talk % 3])
	_talk += 1


func _unwatched() -> void:
	if away() > 12.0 or _pouring:
		return
	var drunk := false
	for i: int in SEATS.size():
		if _full[i]:
			drunk = true
			_fill(i, false)
	if drunk:
		sound("hotel_china", Vector3(0, HIGH, 0), -18.0, 1.3)
	if is_moved and _seat.sitter == null and away() > 2.4:
		_seat_her(false) # And she is back.


func _seat_her(moved: bool) -> void:
	is_moved = moved
	_usurper.position = STOOL + Vector3(0, 0.42, 0) if moved else Vector3(0, 0.47, 0.94)
	_usurper.rotation.y = -2.3 if moved else PI
	_seat.enabled = moved
	_seat.collision_layer = Seat.SEAT_LAYER if moved else 0
	_ask.enabled = not moved
	_ask.collision_layer = 0 if moved else Interactable.LAYER


func _doll(look: Dictionary, at: Vector3, yaw: float) -> HauntedDoll:
	var whole := look.duplicate()
	whole.merge({"sits": true, "size": 1.3, "arms": "wide"})
	return HauntedDoll.make(self, at, whole, yaw)


func _cup_at(i: int) -> Vector3:
	var angle: float = SEATS[i] if i < SEATS.size() else 0.0
	return Vector3(sin(angle) * 0.42, HIGH + 0.008, cos(angle) * 0.42)


func _fill(i: int, now: bool) -> void:
	_full[i] = now
	_tea[i].visible = now


func _lay(root: Node3D) -> void:
	var linen := dress_cloth("plain", Color("d8cfba"), 3.0)
	lathe([Vector2(0.2, 0), Vector2(0.2, 0.02), Vector2(0.05, 0.06), Vector2(0.04, 0.3), Vector2(0.06, HIGH - 0.02), Vector2(0.3, HIGH - 0.015)], Vector3.ZERO, "haunted_wood", root)
	part(folded([Vector2(WIDE + 0.05, 0.08), Vector2(WIDE + 0.03, 0.3), Vector2(WIDE + 0.012, HIGH - 0.05), Vector2(WIDE, HIGH), Vector2(0, HIGH + 0.002)], Vector2.ONE, 15, 0.06, linen), Vector3.ZERO, root)
	part(folded([Vector2(WIDE + 0.056, 0.075), Vector2(WIDE + 0.054, 0.1)], Vector2.ONE, 15, 0.06, dress_cloth("plain", Color("6a2430"))), Vector3.ZERO, root)
	for i: int in 5:
		var at := _cup_at(i)
		lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.05, 0.006), Vector2(0.052, 0.008), Vector2(0.03, 0.004), Vector2(0, 0.004)], at, "#e8e2d4 r0.15", root)
		lathe([Vector2(0.012, 0), Vector2(0.014, 0.004), Vector2(0.022, 0.014), Vector2(0.027, 0.034), Vector2(0.03, 0.04), Vector2(0.026, 0.036), Vector2(0.019, 0.014), Vector2(0, 0.008)], at + Vector3(0, 0.006, 0), "#e8e2d4 r0.15", root)
		part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.0275, 0.033), Vector2(0.0285, 0.033), Vector2(0.0295, 0.038), Vector2(0.0285, 0.038)]), Blocks.material("#b0893c r0.3 m0.8"), 18), at + Vector3(0, 0.006, 0), root)
		tube([at + Vector3(0.026, 0.036, 0), at + Vector3(0.042, 0.034, 0), at + Vector3(0.036, 0.018, 0), at + Vector3(0.02, 0.016, 0)], 0.0022, "#e8e2d4 r0.15", root)
		var tea := cylinder(0.0255, 0.001, at + Vector3(0, 0.035, 0), "#5a2c10 r0.05")
		_tea.append(tea)
		_full.append(false)
		tea.hide()
	# Small cakes, one bitten. And the cards.
	for i: int in 5:
		var at := Vector3(sin(i * 1.26 + 0.6), 0, cos(i * 1.26 + 0.6)) * 0.2 + Vector3(0, HIGH + 0.004, 0)
		lathe([Vector2(0.018, 0), Vector2(0.024, 0.018), Vector2(0.026, 0.02), Vector2(0.014, 0.032), Vector2(0, 0.034)], at, ["#e6c8c8 r0.6", "#d8d0b0 r0.6", "#6a4028 r0.6"][i % 3], root)
		ball(0.005, at + Vector3(0, 0.036, 0), "#8a1c22 r0.3", root)
	var card := pivot(Vector3(0.14, HIGH + 0.02, 0.46), root)
	card.rotation = Vector3(-0.3, 0.12, 0)
	box(Vector3(0.09, 0.04, 0.002), Vector3.ZERO, "#efe6d0 r0.8", card)
	var name_card := words("You", 0.026, Vector3(0.1405, HIGH + 0.0205, 0.4615), Color("2a2230"), "script")
	name_card.rotation = Vector3(-0.3, 0.12, 0)
	_pot = pivot(Vector3(0, HIGH + 0.005, 0))
	_pot.rotation.y = 0.6
	lathe([Vector2(0.03, 0), Vector2(0.034, 0.008), Vector2(0.05, 0.025), Vector2(0.06, 0.055), Vector2(0.052, 0.085), Vector2(0.034, 0.1), Vector2(0.032, 0.104), Vector2(0.03, 0.108), Vector2(0.012, 0.118), Vector2(0.006, 0.122), Vector2(0.01, 0.13), Vector2(0.006, 0.137), Vector2(0, 0.138)], Vector3.ZERO, "#e8e2d4 r0.15", _pot)
	part(loft([Vector3(0.05, 0.035, 0), Vector3(0.08, 0.05, 0), Vector3(0.092, 0.08, 0), Vector3(0.108, 0.098, 0)], [Vector2(0.014, 0.018), Vector2(0.01, 0.012), Vector2(0.007, 0.008), Vector2(0.0065, 0.006)], Blocks.material("#e8e2d4 r0.15"), 12, Vector3.BACK), Vector3.ZERO, _pot)
	tube([Vector3(-0.05, 0.085, 0), Vector3(-0.09, 0.09, 0), Vector3(-0.1, 0.06, 0), Vector3(-0.085, 0.035, 0), Vector3(-0.055, 0.035, 0)], 0.005, "#e8e2d4 r0.15", _pot)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.0605, 0.05), Vector2(0.0615, 0.055), Vector2(0.0605, 0.06)]), Blocks.material("#8a2e3c r0.3"), 24), Vector3.ZERO, _pot)
	fuse(_pot)


## A bentwood chair. Children's ones are lower in the back.
func _chair(at: Vector3, yaw: float, seat: float, back: float, root: Node3D) -> void:
	var chair := pivot(at, root)
	chair.rotation.y = yaw
	var wood := "#2c1a12 r0.4"
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, -0.025), Vector2(0.17, -0.025), Vector2(0.185, -0.012), Vector2(0.18, 0), Vector2(0, 0.004)]), Blocks.material(wood), 20), Vector3(0, seat, 0), chair)
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		tube([Vector3(corner.x * 0.12, seat - 0.02, corner.y * 0.12), Vector3(corner.x * 0.16, 0, corner.y * 0.16)], 0.013, wood, chair)
	for reach: float in [0.17, 0.11]:
		var bow: Array[Vector3] = []
		var top := back if reach > 0.15 else back - 0.09
		for i: int in 13:
			var angle := PI * i / 12.0
			bow.append(Vector3(cos(angle) * reach, seat + (top - seat) * pow(sin(angle), 0.55), -0.14 - 0.05 * sin(angle)))
		tube(bow, 0.011, wood, chair)
	if seat < 0.44: # Something to sit up on.
		rounded(Vector3(0.24, 0.045, 0.24), 0.018, Vector3(0, seat + 0.024, 0), "haunted_velvet_plum", chair)
