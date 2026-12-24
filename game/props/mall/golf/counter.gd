extends Prop
## The counter at Crater Nine: putters, balls, cards, the register, the crew
## board and a flashlight that shows what the paint does not.

const Course := preload("res://game/props/mall/golf/course.gd")
const Painter := preload("res://game/props/mall/golf/painter.gd")

var _board: Label3D
var _card: Label3D
var _drawer: Node3D
var _open := false
var _till: Label3D
var _marks: Array[MeshInstance3D] = []
var _rack: Interactable
var _torch: Node3D
var _torch_handle: Interactable


func _ready() -> void:
	var p := Painter.new()
	_paint(p)
	part(p.commit(Painter.material()), Vector3.ZERO).name = "Counter"
	_rack = handle("Take a putter", Vector3(0.75, 1.0, 0.4), Vector3(-1.75, 0.55, 0.1), _use_rack)
	for i: int in Course.BALLS.size():
		var at := Vector3(-0.92 + i * 0.17, 1.02, 0.1)
		var which := i
		handle(String(Course.BALLS[i][0]) + " ball", Vector3(0.15, 0.12, 0.34), at + Vector3.UP * 0.05, func(_player: Player) -> void: _pick_ball(which))
		var ring := TorusMesh.new()
		ring.inner_radius = 0.026
		ring.outer_radius = 0.034
		ring.material = Blocks.material("#ffffff g1")
		_marks.append(part(ring, at + Vector3(0, 0.0, 0.2)))
	handle("Take a new card", Vector3(0.2, 0.1, 0.22), Vector3(0.12, 1.04, 0.12), _new_card)
	words("CARDS", 0.03, Vector3(0.12, 1.0, 0.277), Color("35f0e4"), "bold")
	_till = words("0.00", 0.05, Vector3(0.62, 1.37, -0.03), Color("8dff4a"), "terminal")
	_till.rotation.y = PI
	_drawer = pivot(Vector3(0.62, 1.04, 0.0))
	rounded(Vector3(0.36, 0.07, 0.3), 0.01, Vector3.ZERO, "#4a3a80 r0.4 g0.25", _drawer)
	handle("Ring the register", Vector3(0.4, 0.36, 0.3), Vector3(0.62, 1.2, 0), _ring)
	_torch = pivot(Vector3(1.02, 1.03, 0.1))
	torch_mesh(_torch)
	_torch.rotation.x = PI / 2.0
	_torch_handle = handle("Take the black light", Vector3(0.12, 0.14, 0.24), Vector3(1.02, 1.06, 0.12), _use_torch)
	_board = words("", 0.125, Vector3(-0.62, 2.0, -1.225), Color("ffd890"), "terminal")
	_card = words("", 0.084, Vector3(0.72, 1.98, -1.225), Color("9ff8f0"), "terminal")
	for label: Label3D in [_board, _card]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.double_sided = false
	_board.position.x = -1.36
	_card.position.x = 0.19
	words("CREWS", 0.17, Vector3(-0.72, 2.72, -1.225), Color("ff8fc0"), "round").double_sided = false
	words("YOUR CARD", 0.17, Vector3(0.74, 2.72, -1.225), Color("58e0d8"), "round").double_sided = false
	_refresh.call_deferred()
	FloorManager.when_complete(func() -> void:
		var course := Course.of(self)
		if course != null:
			course.scored.connect(_refresh))


func _paint(p: Painter) -> void:
	p.rounded(Vector3(2.5, 0.94, 0.56), 0.05, Vector3(0, 0.47, 0), "#20164a", 1.0)
	p.rounded(Vector3(2.62, 0.055, 0.68), 0.025, Vector3(0, 0.965, 0), "#8a4ae0", 0.75)
	for i: int in 3:
		p.box(Vector3(2.52, 0.022, 0.01), Vector3(0, 0.2 + i * 0.09, 0.282), ["#ff4fa8", "#ffb52e", "#35f0e4"][i])
	for i: int in 7: # The phases of the moon along the front.
		var x := -0.99 + i * 0.33
		p.rod(0.11, 0.012, Vector3(x, 0.66, 0.282), "#fff0c0", 0.95, Vector3(90, 0, 0), 24)
		if i != 3:
			var slide := (i - 3) * 0.062
			p.rod(0.112, 0.014, Vector3(x - slide, 0.66, 0.283), "#20164a", 1.0, Vector3(90, 0, 0), 24)
	# The rack.
	p.rounded(Vector3(0.7, 0.08, 0.36), 0.03, Vector3(-1.75, 0.04, 0.05), "#20164a")
	for y: float in [0.42, 0.8]:
		p.rounded(Vector3(0.7, 0.04, 0.07), 0.015, Vector3(-1.75, y, -0.06), "#8a4ae0", 0.75)
	for x: float in [-2.08, -1.42]:
		p.rounded(Vector3(0.05, 0.86, 0.07), 0.02, Vector3(x, 0.43, -0.09), "#20164a")
	for i: int in 5:
		var x := -2.0 + i * 0.125
		p.rounded(Vector3(0.05, 0.03, 0.12), 0.01, Vector3(x, 0.1, 0.06), Course.BALLS[i][1])
		p.tube([Vector3(x, 0.11, 0.02), Vector3(x, 0.7, -0.02)], 0.007, "#dfe4ff", 0.7, 6)
		p.tube([Vector3(x, 0.7, -0.02), Vector3(x, 0.98, -0.04)], 0.014, Course.BALLS[i][1], 0.8, 8)
	# Balls in their tray.
	p.rounded(Vector3(0.92, 0.03, 0.36), 0.01, Vector3(-0.58, 1.0, 0.1), "#120c2c")
	for i: int in 6:
		p.box(Vector3(0.012, 0.06, 0.34), Vector3(-1.01 + i * 0.172, 1.03, 0.1), "#8a4ae0", 0.8)
	for i: int in 5:
		for j: int in 8:
			p.ball(Vector3.ONE * 0.06, Vector3(-0.955 + i * 0.172 + (j % 2) * 0.064, 1.045, -0.02 + (j / 2) * 0.066), Course.BALLS[i][1], 1.0, 12)
	# Cards, a cup of pencils, the till and the cradle.
	for i: int in 6:
		p.box(Vector3(0.13, 0.004, 0.19), Vector3(0.12, 0.997 + i * 0.004, 0.12), "#e8ecff", 0.75, Vector3(0, i * 3 - 8, 0))
	p.lathe([Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.04, 0.09), Vector2(0.034, 0.09), Vector2(0.03, 0.01), Vector2(0.0, 0.01)], Vector3(0.29, 0.99, 0.08), "#ff7a50", 0.9, 14)
	for i: int in 5:
		p.rod(0.004, 0.13, Vector3(0.29 + cos(i * 1.3) * 0.016, 1.07, 0.08 + sin(i * 1.3) * 0.016), "#ffe45e", 1.0, Vector3(cos(i * 2.0) * 9, 0, sin(i * 2.0) * 9), 6)
	p.rounded(Vector3(0.4, 0.09, 0.34), 0.02, Vector3(0.62, 1.04, 0.01), "#2c2060")
	p.rounded(Vector3(0.38, 0.2, 0.2), 0.03, Vector3(0.62, 1.17, 0.06), "#3a2c78")
	p.rounded(Vector3(0.24, 0.1, 0.05), 0.015, Vector3(0.62, 1.37, 0.0), "#120c2c")
	p.rod(0.02, 0.1, Vector3(0.62, 1.3, 0.02), "#3a2c78")
	for i: int in 12:
		p.rounded(Vector3(0.035, 0.022, 0.025), 0.006, Vector3(0.52 + (i % 4) * 0.05, 1.13 + (i / 4) * 0.045, -0.048), ["#ff4fa8", "#35f0e4", "#ffb52e"][i / 4], 0.9)
	p.rounded(Vector3(0.1, 0.05, 0.22), 0.015, Vector3(1.02, 1.0, 0.1), "#120c2c")
	p.ball(Vector3.ONE * 0.012, Vector3(1.02, 1.0, 0.215), "#8dff4a", 1.3, 8)
	# Two boards on the wall behind.
	for board: Array in [[-0.72, "#ff4fa8"], [0.74, "#35f0e4"]]:
		p.rounded(Vector3(1.42, 1.72, 0.04), 0.02, Vector3(board[0], 2.08, -1.26), board[1], 0.9)
		p.rounded(Vector3(1.37, 1.67, 0.05), 0.02, Vector3(board[0], 2.08, -1.26), "#0c0820")


func _refresh() -> void:
	var course := Course.of(self)
	if course == null:
		return
	var lines := PackedStringArray()
	for row: Array in (course.board() as Array).slice(0, 9):
		lines.append(String(row[0]).rpad(10, ".") + str(row[1]).lpad(3, "."))
	_board.text = "\n".join(lines)
	_card.text = "\n".join(course.card_text().split("\n").slice(2))
	for i: int in _marks.size():
		_marks[i].visible = i == course.color


func _use_rack(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, "golf_putter"):
		hands.discard()
		sound("mall_golf_putt", Vector3(-1.7, 0.6, 0), -8.0, 0.8)
		return
	hands.take(make_putter())
	sound("mall_golf_putt", Vector3(-1.7, 0.6, 0), -8.0, 1.2)
	Captions.say(self, "A putter, and a card on a string.")


func make_putter() -> Held:
	var putter := Held.new(&"golf_putter", "Putter", Vector3(0.14, 0.05, 0.9))
	var p := Painter.new()
	Course.club(p)
	var mesh := part(p.commit(Painter.material()), Vector3.ZERO, putter)
	mesh.visibility_range_end = 0.0
	putter.pose = Transform3D(Basis.from_euler(Vector3(0.95, 0.35, -0.25)), Vector3(0.2, -0.42, -0.95))
	putter.verb = "Look at the card"
	var card := Node3D.new()
	card.name = "Card"
	putter.add_child(card)
	card.transform = putter.pose.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(-0.03, -0.01, -0.34))
	var paper := Painter.new()
	paper.rounded(Vector3(0.262, 0.222, 0.002), 0.001, Vector3(0, 0, -0.003), "#ff4fa8", 0.9)
	paper.rounded(Vector3(0.254, 0.214, 0.003), 0.001, Vector3(0, 0, -0.002), "#0e0a26", 1.0)
	part(paper.commit(Painter.material()), Vector3.ZERO, card).visibility_range_end = 0.0
	var text := words("", 0.0148, Vector3(-0.121, 0, 0.002), Color("c8fff8"), "terminal", card)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.hide()
	putter.on_use = func(by: Player) -> void:
		var course := Course.of(by)
		if course == null:
			return
		card.visible = not card.visible
		text.text = course.card_text()
		putter.verb = "Put the card away" if card.visible else "Look at the card"
		Sounds.play(by.camera, "page", Vector3(0, 0, -0.3), -12.0)
		Hands.of(by).describe()
	return putter


func _pick_ball(which: int) -> void:
	sound("mall_golf_cup", Vector3(-0.9 + which * 0.17, 1.0, 0.1), -14.0, 1.3)
	var course := Course.of(self)
	course.set_color(which)
	Captions.say(self, ["Green. It hums if you hold it to your ear.", "Pink. There are fewer of these every week.", "Blue, like the edge of the Earth.", "Orange. Easy to find in the dark.", "White. The serious choice."][which])
	_refresh()


func _new_card(_player: Player) -> void:
	sound("page", Vector3(0.1, 1.0, 0.1), -6.0)
	Course.of(self).new_card()
	Captions.say(self, "A clean card. Nine empty boxes.")


func _ring(_player: Player) -> void:
	_open = not _open
	sound("mall_golf_register" if _open else "mall_beds_pillow", _drawer.position, -6.0)
	create_tween().tween_property(_drawer, "position:z", -0.2 if _open else 0.0, 0.16)
	_till.text = "NO SALE" if _open else "0.00"
	if _open:
		Captions.say(self, "Admission is a moon rock. There are eight in the drawer.")


static func torch_mesh(parent: Node3D) -> void:
	var p := Painter.new()
	p.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.02, 0.12), Vector2(0.03, 0.15), Vector2(0.03, 0.18), Vector2(0.026, 0.18), Vector2(0.024, 0.172), Vector2(0.0, 0.172)], Vector3.ZERO, "#3a2c78", 0.9, 16)
	p.rod(0.0245, 0.003, Vector3(0, 0.175, 0), "#b48aff", 1.5, Vector3.ZERO, 16)
	p.hoop(0.028, 0.033, Vector3(0, 0.15, 0), "#ff4fa8")
	var node := MeshInstance3D.new()
	node.mesh = p.commit(Painter.material("paint", " always"))
	parent.add_child(node)


func _use_torch(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, "golf_torch"):
		hands.discard()
		_torch.show()
		_torch_handle.prompt = "Take the black light"
		return
	if not _torch.visible:
		Captions.say(self, "The cradle is empty. You had it last.")
		_torch.show()
		_torch_handle.prompt = "Take the black light"
		return
	_torch.hide()
	_torch_handle.prompt = "Put the black light back"
	var torch := Held.new(&"golf_torch", "Black light", Vector3(0.06, 0.18, 0.06))
	torch_mesh(torch)
	torch.pose = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.1), Vector3(0.17, -0.17, -0.3))
	torch.data = {"on": true}
	torch.verb = "Switch off"
	var beam := SpotLight3D.new()
	beam.name = "Beam"
	beam.light_color = Color("7a3cff")
	beam.light_energy = 5.0
	beam.spot_range = 7.0
	beam.spot_angle = 24.0
	beam.light_bake_mode = Light3D.BAKE_DISABLED
	beam.rotation.x = PI / 2.0
	beam.position.y = 0.18
	torch.add_child(beam)
	torch.on_use = func(by: Player) -> void:
		torch.data.on = not torch.data.on
		beam.visible = torch.data.on
		torch.verb = "Switch off" if torch.data.on else "Switch on"
		Sounds.play(by.camera, "mall_golf_torch", Vector3(0, 0, -0.3), -8.0)
		Hands.of(by).describe()
	hands.take(torch)
	sound("mall_golf_torch", _torch.position, -8.0)
	Captions.say(self, "Some of the paint in here only shows up close.")
