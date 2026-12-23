extends Prop
## The coat check: a rail of numbered hangers, one coat, a bell and a roll of tickets.

const RAIL := Vector3(0, 1.72, -0.24)
const HOOKS := 15
const ITS_NUMBER := 11
const BRASS := "#b08a3c r0.28 m1"
const WOOL := "#5a1518 r0.95"
const BELL := Vector3(0.42, 1.03, 0.42)
const ROLL := Vector3(0.74, 1.03, 0.40)

## How many things have come out of the pockets.
var found := 0
var ticket := 12

var _hangers: Array[Node3D] = []
var _coat: Node3D
var _pocket: Interactable
var _claim: Document
var _number: Label3D
var _swing: Tween


func _ready() -> void:
	remember()
	for i: int in HOOKS:
		_hang(i + 1, -0.86 + i * 0.123)
	words("COATS", 0.2, Vector3(0, 2.15, 0.574), Color("cdbf9f"), "bold")
	for side: float in [-1.0, 1.0]:
		words("11", 0.13, Vector3(side * 0.62, 2.15, 0.574), Color("d9a030"), "script")
	lamp(Vector3(0, 1.85, 0.2), Color("ffb469"), 0.8, 2.4).light_specular = 0.05
	box(Vector3(1.7, 0.02, 0.03), Vector3(0, 1.93, 0.47), "#ffc67c g1.2")
	_make_bell()
	_make_roll()
	var sign_board := Document.new()
	sign_board.text = "bowling_bar/coat_rules"
	sign_board.lying = false
	sign_board.position = Vector3(-0.62, 1.12, 0.42)
	sign_board.rotation.x = -0.22
	add_child(sign_board)
	box(Vector3(0.25, 0.17, 0.005), Vector3(-0.62, 1.118, 0.416), "bowling_walnut").rotation.x = -0.22
	box(Vector3(0.26, 0.015, 0.05), Vector3(-0.62, 1.036, 0.42), BRASS)
	_claim = Document.new()
	_claim.text = "bowling_bar/claim"
	_claim.enabled = false
	_claim.position = Vector3(0.1, 1.034, 0.44)
	_claim.rotation.y = -0.2
	add_child(_claim)
	handle("Slide the hangers", Vector3(0.95, 0.4, 0.3), Vector3(-0.4, 1.6, -0.2), func(_player: Player) -> void:
		sound("bowling_bar_hanger", RAIL, -8.0, randf_range(0.95, 1.1))
		_sway(0.22))
	_show()


func capture() -> Variant:
	return {"found": found, "ticket": ticket}


func restore(state: Variant) -> void:
	found = int(state.found)
	ticket = int(state.ticket)
	_show()


func _show() -> void:
	_number.text = str(ticket)
	_claim.visible = found >= 2
	_claim.enabled = _claim.visible


func _hang(number: int, x: float) -> void:
	var hanger := pivot(RAIL + Vector3(x, 0, 0))
	_hangers.append(hanger)
	hanger.rotation.y = 0.12 * sin(number * 2.3)
	var hook: Array[Vector3] = []
	for i: int in 9:
		var angle := lerpf(-0.6, PI, i / 8.0)
		hook.append(Vector3(0, sin(angle) * 0.02, cos(angle) * 0.02))
	hook.append_array([Vector3(0, -0.03, -0.012), Vector3(0, -0.06, 0)] as Array[Vector3])
	var still := pivot(Vector3.ZERO, hanger)
	tube(hook, 0.0025, "chrome", still)
	var arms: Array[Vector3] = []
	for i: int in 9:
		var along := (i - 4) / 4.0
		arms.append(Vector3(0, -0.06 - 0.075 * absf(along) ** 1.4, along * 0.205))
	tube(arms, 0.0085, "bowling_walnut", still)
	cylinder(0.024, 0.003, Vector3.ZERO, BRASS, still).transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -0.1, 0.235))
	BarMesh.merge(still)
	var tag := words(str(number), 0.022, Vector3(0, -0.1, 0.238), Color("2a1c14"), "bold", hanger)
	tag.no_depth_test = false
	if number == ITS_NUMBER:
		_make_coat(hanger)


## A heavy red coat, shoulders along the hanger. The pocket is on the side toward the counter.
func _make_coat(hanger: Node3D) -> void:
	hanger.rotation.y = -1.05 # Turned a little out from the row, so it can be seen.
	_coat = pivot(Vector3.ZERO, hanger)
	var cloth := pivot(Vector3.ZERO, _coat)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.24, -1.12), Vector2(0.235, -0.9), Vector2(0.21, -0.55), Vector2(0.205, -0.3), Vector2(0.215, -0.2), Vector2(0.19, -0.145), Vector2(0.11, -0.095), Vector2(0.062, -0.07), Vector2(0.055, -0.07)]), Blocks.material(WOOL), 28, Vector2(0.46, 1.0)), Vector3.ZERO, cloth)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0, -1.1), Vector2(0.235, -1.12)]), Blocks.material("#2a0c0e r0.95"), 28, Vector2(0.46, 1.0)), Vector3.ZERO, cloth)
	for side: float in [-1.0, 1.0]: # Sleeves, cuffs and lapels.
		tube([Vector3(0, -0.17, side * 0.185), Vector3(0.012, -0.34, side * 0.245), Vector3(0.03, -0.55, side * 0.262), Vector3(0.05, -0.73, side * 0.255)], 0.057, WOOL, cloth)
		tube([Vector3(0.043, -0.67, side * 0.257), Vector3(0.051, -0.745, side * 0.2545)], 0.062, "#46101a r0.95", cloth)
	var collar: Array[Vector3] = []
	for i: int in 13:
		var angle := lerpf(-2.3, 2.3, i / 12.0)
		collar.append(Vector3(-cos(angle) * 0.062, -0.075 - 0.05 * absf(angle / 2.3) ** 3.0, sin(angle) * 0.078))
	tube(collar, 0.021, "#46101a r0.95", cloth)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0.045, -0.12, side * 0.06), Vector3(0.082, -0.2, side * 0.045), Vector3(0.0985, -0.33, side * 0.012)], 0.015, "#46101a r0.95", cloth)
		var flap := rounded(Vector3(0.012, 0.045, 0.12), 0.005, Vector3(0.0955, -0.66, side * 0.105), "#46101a r0.95", cloth)
		flap.rotation.y = -side * 0.22
	for i: int in 4:
		var button := cylinder(0.012, 0.006, Vector3(0.1 + i * 0.0022, -0.36 - i * 0.12, 0.0), BRASS, cloth)
		button.rotation.z = PI / 2.0
	tube([Vector3(0.0985, -0.33, 0.0), Vector3(0.1015, -0.6, 0.0), Vector3(0.11, -1.115, 0.0)], 0.0022, "#3a0c10 r0.95", cloth)
	BarMesh.merge(cloth)
	_pocket = handle("Check the pockets", Vector3(0.24, 0.95, 0.5), Vector3(0, -0.6, 0), _search, _coat)


func _search(player: Player) -> void:
	sound("bowling_bar_cloth", RAIL + Vector3(0.3, -0.6, 0), -10.0)
	_sway(0.05)
	match found:
		0:
			Hands.of(player).take(BarMatches.book_to_carry())
			Captions.say(self, "A matchbook. None used.")
		1:
			Captions.say(self, "A claim ticket. You put it on the counter.")
		2:
			var item := Held.new(&"pencil", "Tiny pencil", Vector3(0.01, 0.01, 0.085))
			item.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.5, 0)), Vector3(0.12, -0.13, -0.3))
			for piece: Array in [[Shapes.tube(PackedVector3Array([Vector3(0, 0.004, -0.03), Vector3(0, 0.004, 0.04)]), 0.0036, Blocks.material("#d9a030 r0.4"), 6)], [Shapes.tube(PackedVector3Array([Vector3(0, 0.004, -0.031), Vector3(0, 0.004, -0.037)]), 0.0024, Blocks.material("#e0cda4 r0.8"), 6)], [Shapes.tube(PackedVector3Array([Vector3(0, 0.004, -0.036), Vector3(0, 0.004, -0.041)]), 0.0011, Blocks.material("#23211f r0.6"), 6)]]:
				var node := MeshInstance3D.new()
				node.mesh = piece[0]
				item.add_child(node)
			item.verb = "Look"
			item.on_use = func(_by: Player) -> void: Captions.say(item, "The kind they give you for keeping score. Bitten at one end.")
			Hands.of(player).take(item)
		_:
			Captions.say(self, "Nothing else. The lining is still warm." if found == 3 else "Empty.")
	found = mini(found + 1, 4)
	_show()


func _make_bell() -> void:
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.008), Vector2(0, 0.008)], BELL, "bowling_walnut")
	lathe([Vector2(0.04, 0.012), Vector2(0.041, 0.018), Vector2(0.032, 0.038), Vector2(0.014, 0.047), Vector2(0, 0.048)], BELL, BRASS)
	var knob := pivot(BELL)
	cylinder(0.004, 0.018, Vector3(0, 0.055, 0), "chrome", knob)
	ball(0.007, Vector3(0, 0.065, 0), "chrome", knob)
	handle("Ring the bell", Vector3(0.11, 0.09, 0.11), BELL + Vector3(0, 0.04, 0), func(_player: Player) -> void:
		sound("order_bell", BELL, -8.0, 1.15)
		var tween := create_tween()
		tween.tween_property(knob, "position:y", BELL.y - 0.006, 0.05)
		tween.tween_property(knob, "position:y", BELL.y, 0.12)
		await get_tree().create_timer(3.2, false).timeout
		sound("bowling_bar_hanger", RAIL + Vector3(-0.6, 0, 0), -18.0, 0.9) # Somebody heard.
		_sway(0.06))


func _make_roll() -> void:
	box(Vector3(0.1, 0.012, 0.09), ROLL + Vector3(0, 0.006, 0), BRASS)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.006, 0.09, 0.05), ROLL + Vector3(side * 0.046, 0.055, 0), BRASS)
	var drum := cylinder(0.036, 0.075, ROLL + Vector3(0, 0.068, 0), "#d8a878 r0.9")
	drum.rotation.z = PI / 2.0
	var strip := box(Vector3(0.07, 0.0012, 0.062), ROLL + Vector3(0, 0.024, 0.055), "#d8a878 r0.9")
	strip.rotation.x = 0.28
	_number = words("12", 0.026, ROLL + Vector3(0, 0.0255, 0.057), Color("3a1a14"), "typed")
	_number.rotation.x = -PI / 2.0 + 0.28
	handle("Take a ticket", Vector3(0.13, 0.13, 0.17), ROLL + Vector3(0, 0.06, 0.02), func(player: Player) -> void:
		sound("bowling_bar_ticket", ROLL, -8.0)
		var item := Held.new(StringName("coat_ticket:%d" % ticket), "Ticket No. %d" % ticket, Vector3(0.07, 0.004, 0.04))
		item.pose = Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0.12, -0.13, -0.3))
		var paper := MeshInstance3D.new()
		paper.mesh = Blocks.box_mesh(Vector3(0.07, 0.0012, 0.042), "#d8a878 r0.9")
		item.add_child(paper)
		var label := Label3D.new()
		label.text = "No. %d" % ticket
		label.font = Lettering.font("typed")
		label.font_size = 64
		label.pixel_size = 0.016 / 64.0
		label.outline_size = 0
		label.modulate = Color("3a1a14")
		label.rotation.x = -PI / 2.0
		label.position.y = 0.0012
		item.add_child(label)
		Hands.of(player).take(item)
		ticket += 1
		_show())


func _sway(amount: float) -> void:
	if _swing != null:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_method(func(time: float) -> void:
		for i: int in _hangers.size():
			var push := amount * exp(-time * 1.3) * (0.3 if i + 1 == ITS_NUMBER else 1.0)
			_hangers[i].rotation.x = sin(time * 6.5 + i * 0.35) * push
			_hangers[i].rotation.z = sin(time * 5.0 + i * 0.5) * push * 0.8, 0.0, 4.0, 4.0)
