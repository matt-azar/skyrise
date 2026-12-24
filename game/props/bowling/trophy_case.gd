extends Prop
## Team photographs and every prize the league has given, behind sliding glass.

const LOW := 0.511
const MID := 1.041
const TOP := 1.531
const PHOTOS: Array[Array] = [
	["photo_gutter_balls", "Fourth place, four years running. Out of four."],
	["photo_third_shift", "Straight from the plant, and straight back after."],
	["photo_late_elevator", "They left room."],
	["photo_pin_pals", "Second from the right is Dot."],
]
## Place, size of the space round it, plate, what is engraved, and where the plate goes.
const PRIZES: Array[Array] = [
	[Vector3(-0.86, LOW, -0.03), Vector3(0.17, 0.44, 0.16), "Otto", "High average, 1968. Otto, Third Shift. 201.", Vector3(0, 0.043, 0.055)],
	[Vector3(-0.52, LOW, -0.05), Vector3(0.15, 0.34, 0.14), "1963", "Most improved, 1963. Ivy. She asked us to check the arithmetic.", Vector3(0, 0.043, 0.046)],
	[Vector3(0.0, LOW, -0.05), Vector3(0.22, 0.5, 0.18), "Pin Pals", "League champions, 1971. Pin Pals.", Vector3(0, 0.043, 0.064)],
	[Vector3(0.42, LOW, -0.04), Vector3(0.24, 0.3, 0.18), "1974", "Handicap Cup, 1974. Late Elevator, bowling three.", Vector3(0, 0.036, 0.082)],
	[Vector3(0.82, LOW, -0.03), Vector3(0.17, 0.42, 0.16), "Gus", "Last place, undisputed. The Gutter Balls. 1964, 1965, 1966, 1967.", Vector3(0, 0.043, 0.0505)],
	[Vector3(-0.98, MID, -0.05), Vector3(0.13, 0.3, 0.13), "Perfect", "Perfect attendance. Ivy. 1962 to date.", Vector3(0, 0.043, 0.0415)],
	[Vector3(0.93, MID, -0.05), Vector3(0.2, 0.24, 0.16), "Sal", "Best sport, 1966. Sal, who has never once bowled.", Vector3(0, 0.026, 0.061)],
]
const LIFTED := Vector3(0.88, TOP, -0.03)

var open_side := 0

var _doors: Array[Node3D] = []
var _panes: Array[Interactable] = []
var _cup: Node3D
var _cup_handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	for i: int in 2:
		var door := pivot(Vector3(-0.575 if i == 0 else 0.575, 1.265, 0.196 - i * 0.022))
		var frame := BowlingAssembly.new()
		for side: float in [-1.0, 1.0]:
			frame.box(Vector3(0.016, 1.49, 0.014), Vector3(side * 0.578, 0, 0), "#b08a3c r0.28 m1")
			frame.box(Vector3(1.17, 0.016, 0.014), Vector3(0, side * 0.737, 0), "#b08a3c r0.28 m1")
		frame.lathe([Vector2(0.022, 0), Vector2(0.022, 0.003), Vector2(0.016, 0.001), Vector2(0, 0.001)], Vector3(-0.53 if i == 0 else 0.53, -0.1, 0.006), "#b08a3c r0.28 m1", Vector3(90, 0, 0))
		part(frame.build(), Vector3.ZERO, door)
		var pane := box(Vector3(1.15, 1.47, 0.004), Vector3.ZERO, "glass", door)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_doors.append(door)
		_panes.append(handle("Slide the glass", Vector3(1.17, 1.49, 0.014), Vector3.ZERO, func(_player: Player) -> void: _slide(0 if open_side == i + 1 else i + 1), door))
		await FloorManager.breathe(self)
	var plates := BowlingAssembly.new()
	for prize: Array in PRIZES:
		var at := prize[0] as Vector3
		var space := prize[1] as Vector3
		plates.box(Vector3(0.075, 0.022, 0.002), at + (prize[4] as Vector3), "#c9a24a r0.25 m0.9")
		plates.text(prize[2], 0.017, at + (prize[4] as Vector3) + Vector3(0, 0, 0.0016), "#23211f r0.6", "bold")
		handle("Read the plate", space, at + Vector3(0, space.y / 2.0, 0), func(_player: Player) -> void: Captions.say(self, prize[3]))
		await FloorManager.breathe(self)
	for i: int in 3: # Plaques at the back of the top shelf
		plates.text(["OCT 9, 1962", "WALT", "PELL AWARD"][i], 0.026, Vector3(-0.62 + i * 0.37, TOP + 0.078, -0.103), "#23211f r0.6", "bold", Vector3(-9, 0, 0))
	part(plates.build(), Vector3.ZERO)
	await FloorManager.breathe(self)
	for i: int in PHOTOS.size():
		var x := -0.62 + i * 0.4
		var picture := BowlingPicture.make(PHOTOS[i][0], Vector2(0.3, 0.244), "Look at the photograph", PHOTOS[i][1])
		add_child(picture)
		picture.position = Vector3(x, MID + 0.014, -0.05)
		picture.rotation = Vector3(-0.16, -0.05 * (i - 1.5), 0)
		var frame := BowlingAssembly.new()
		for side: float in [-1.0, 1.0]:
			frame.box(Vector3(0.012, 0.268, 0.014), Vector3(side * 0.156, 0.122, -0.003), "#b08a3c r0.28 m1")
			frame.box(Vector3(0.3, 0.012, 0.014), Vector3(0, 0.122 + side * 0.128, -0.003), "#b08a3c r0.28 m1")
		frame.box(Vector3(0.31, 0.26, 0.006), Vector3(0, 0.122, -0.006), "#23211f r0.8")
		frame.box(Vector3(0.05, 0.2, 0.005), Vector3(0, 0.09, -0.045), "#23211f r0.8", Vector3(24, 0, 0))
		part(frame.build(), Vector3.ZERO, picture)
		await FloorManager.breathe(self)
	_cup = pivot(LIFTED)
	part(_prize_mesh(), Vector3.ZERO, _cup)
	_cup_handle = handle("Lift out the trophy", Vector3(0.14, 0.26, 0.14), LIFTED + Vector3(0, 0.12, 0), _lift)
	handle("Read the plaque", Vector3(0.2, 0.26, 0.08), Vector3(-0.62, TOP + 0.13, -0.12), func(_player: Player) -> void: Captions.say(self, "Opened October 9, 1962. A Tuesday."))
	handle("Read the plaque", Vector3(0.2, 0.26, 0.08), Vector3(-0.25, TOP + 0.13, -0.12), func(_player: Player) -> void: Captions.say(self, "To Walt. For keeping six running. 1973."))
	handle("Read the plaque", Vector3(0.2, 0.26, 0.08), Vector3(0.12, TOP + 0.13, -0.12), func(_player: Player) -> void: Captions.say(self, "The Pell Award. Not yet given."))
	handle("Look at the ball", Vector3(0.17, 0.18, 0.17), Vector3(0.52, TOP + 0.09, -0.02), func(_player: Player) -> void: Captions.say(self, "The first ball ever rolled here. One pin."))
	lamp(Vector3(0, 1.93, 0.12), Color("ffcf90"), 0.7, 1.9)


func capture() -> Variant:
	return open_side


func restore(state: Variant) -> void:
	open_side = int(state)
	for i: int in 2:
		_doors[i].position.x = _door_x(i)


func _door_x(i: int) -> float:
	var home := -0.575 if i == 0 else 0.575
	return -home * 0.985 if open_side == i + 1 else home


func _slide(side: int) -> void:
	open_side = side
	sound("bowling_glass_door", Vector3(0, 1.2, 0.2), -10.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i: int in 2:
		_tween.tween_property(_doors[i], "position:x", _door_x(i), 0.7)


func _prize_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.11, 0.018, 0.09), 0.003, Vector3(0, 0.009, 0), "marble_black")
	made.rounded(Vector3(0.09, 0.05, 0.074), 0.004, Vector3(0, 0.043, 0), "bowling_walnut")
	made.box(Vector3(0.07, 0.026, 0.002), Vector3(0, 0.043, 0.0378), "#c9a24a r0.25 m0.9")
	made.text("IVY  210", 0.017, Vector3(0, 0.043, 0.0394), "#23211f r0.6", "bold")
	made.lathe([Vector2(0.026, 0), Vector2(0.02, 0.008), Vector2(0.016, 0.03), Vector2(0.02, 0.05), Vector2(0.028, 0.055), Vector2(0, 0.055)], Vector3(0, 0.068, 0), "#1d6b6e r0.3")
	made.whole(BowlingAssembly.model("figures", "woman"), Transform3D(Basis(Vector3.UP, 0.4), Vector3(0, 0.123, 0)))
	return made.build()


func _lift(player: Player) -> void:
	if not _cup.visible:
		if Hands.has(self, "bowling_trophy"):
			Hands.of(player).discard()
			_cup.show()
			_cup_handle.prompt = "Lift out the trophy"
			sound("bowling_wood", LIFTED, -8.0)
		return
	_cup.hide()
	_cup_handle.prompt = "Put the trophy back"
	var trophy := Held.new(&"bowling_trophy", "Trophy", Vector3(0.11, 0.25, 0.09))
	trophy.pose = Transform3D(Basis(Vector3.UP, -0.25), Vector3(0.17, -0.3, -0.46))
	trophy.verb = "Read the plate"
	trophy.on_use = func(by: Player) -> void: Captions.say(by, "High game, 210. Nine frames. Ivy.")
	part(_prize_mesh(), Vector3.ZERO, trophy)
	sound("bowling_wood", LIFTED, -10.0, 1.2)
	Hands.of(player).take(trophy)
	Captions.say(self, "There is a clean ring where it stood. No dust anywhere else, either.")
