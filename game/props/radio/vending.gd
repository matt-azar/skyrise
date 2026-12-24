extends Prop
## Sixteen coils of food nobody restocks. It takes no money and shows a credit.

const FRONT := 0.40
const WINDOW := Vector3(-0.14, 1.25, 0.27)
const ACROSS := 0.142
const DOWN := 0.225
const TRAY := Vector3(-0.14, 0.4, 0.3)
const CELL := Vector2i(160, 200)
## Name, size of the packet, paper, ink, and what each bite is like.
const SNACKS: Array[Dictionary] = [
	{"name": "Salted Hours", "paper": "b8532a", "ink": "f4e6c4", "bites": ["Pretzels, shaped like the number eight.", "Lying on its side."]},
	{"name": "Hush Chips", "paper": "1f4a4c", "ink": "e8dcc0", "bites": ["They make no sound at all.", "Neither do you."]},
	{"name": "Dusk Bar", "paper": "3a2018", "ink": "e0b050", "bites": ["Dark chocolate and something darker.", "It lasts until morning."]},
	{"name": "Peanut Ledger", "paper": "d8a13a", "ink": "4a2414", "bites": ["Forty peanuts. You counted.", "Forty-one."]},
	{"name": "Lemon Static", "paper": "e6d24a", "ink": "2a3a3c", "bites": ["It crackles.", "For a second you pick up a ball game."]},
	{"name": "Two Crackers", "paper": "e8dcc0", "ink": "8a2a1a", "bites": ["One cracker.", "The other cracker."]},
	{"name": "Overnight Oats", "paper": "8a9a6a", "ink": "f4ecd8", "bites": ["Oats, raisins, patience.", "It was ready before you were."]},
	{"name": "Gum", "paper": "f0eee6", "ink": "3a3a3a", "bites": ["Mint, briefly.", "Now it is just something you are doing."]},
]
const SANDWICH := {"name": "Sandwich", "paper": "efe9da", "ink": "9a8f78", "bites": ["Egg and cress. Still warm.", "The crusts were cut off, the way you like."]}
const HINT := "[A] [D] [W] [S]  Choose     [Space]  Buy"

var slot := Vector2i.ZERO
var busy := false
## Snacks lying in the tray, by number. 8 is the sandwich.
var tray: Array = []

var _art: BackRoomArt
var _station: PropStation
var _screen: Label3D
var _frame: Node3D
var _falling: MeshInstance3D
var _in_tray: Node3D
var _take: Interactable


func _ready() -> void:
	remember()
	_make_art()
	var fronts := MeshInstance3D.new()
	fronts.mesh = _fronts()
	fronts.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(fronts)
	for row: int in 4:
		for column: int in 4:
			words("%s%d" % ["ABCD"[row], column + 1], 0.02, _at(Vector2i(column, row)) + Vector3(0, -0.092, 0.075), Color("ffd9a0"), "sign")
	_screen = words("", 0.026, Vector3(0.335, 1.545, FRONT + 0.006), Color("ffb04a"), "terminal")
	_frame = pivot(_at(slot) + Vector3(0, 0, 0.05))
	var w := ACROSS / 2.0 - 0.006
	var h := 0.085
	tube([Vector3(-w, -h, 0), Vector3(w, -h, 0), Vector3(w, h, 0), Vector3(-w, h, 0), Vector3(-w, -h, 0)], 0.0025, "#ffb04a g2.5", _frame)
	_frame.hide()
	_falling = part(_front(0), Vector3.ZERO)
	_falling.hide()
	_in_tray = pivot(TRAY)
	_station = station("Use the vending machine", HINT, Vector3(0.86, 1.05, 0.1), Vector3(0, 1.3, FRONT + 0.02), Vector3(0.02, 1.3, FRONT + 1.02), Vector3(0.02, 1.2, FRONT))
	_station.began.connect(func() -> void:
		_frame.show()
		_choose(Vector2i.ZERO))
	_station.finished.connect(func() -> void:
		_frame.hide()
		_idle_screen())
	_station.pressed.connect(_on_pressed)
	_take = handle("", Vector3(0.5, 0.26, 0.2), TRAY + Vector3(0, 0.03, 0.08), _on_take)
	_idle_screen()
	_show_tray()


func capture() -> Variant:
	return tray


func restore(state: Variant) -> void:
	tray.clear()
	for number: float in state:
		tray.append(int(number))
	_show_tray()


func snack_at(place: Vector2i) -> int:
	return 8 if place == Vector2i(3, 3) else (place.y * 4 + place.x * 3 + place.y / 2) % 8


func buy(place: Vector2i) -> void:
	if busy:
		return
	busy = true
	sound("radio_keypad", Vector3(0.33, 1.4, FRONT), -12.0)
	_press_key()
	var number := snack_at(place)
	if number == 8:
		_screen.text = "SOLD OUT"
		await get_tree().create_timer(1.8, false).timeout
		_screen.text = "ONE MOMENT"
		await get_tree().create_timer(1.6, false).timeout
	_screen.text = "THANK YOU"
	sound("radio_vend", WINDOW, -4.0)
	_falling.mesh = _front(number)
	_falling.position = _at(place) + Vector3(0, 0, 0.012)
	_falling.rotation = Vector3.ZERO
	_falling.show()
	var fall := create_tween()
	fall.tween_property(_falling, "position:z", _falling.position.z + 0.075, 1.45)
	fall.tween_property(_falling, "position:y", TRAY.y + 0.1, 0.18 + 0.07 * (3 - place.y)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.parallel().tween_property(_falling, "rotation:x", -1.4, 0.3)
	await fall.finished
	_falling.hide()
	tray.append(number)
	if tray.size() > 4:
		tray.pop_front()
	_show_tray()
	busy = false
	if _station.in_use():
		_choose(Vector2i.ZERO)
	else:
		_idle_screen()


func _on_pressed(event: InputEvent) -> void:
	var step := Vector2i(int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left")),
			int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward")))
	if step != Vector2i.ZERO:
		_choose(step)
		sound("radio_keypad", Vector3(0.33, 1.4, FRONT), -22.0, 0.8)
	elif event.is_action_pressed(&"fire"):
		buy(slot)


func _choose(step: Vector2i) -> void:
	slot = Vector2i(posmod(slot.x + step.x, 4), posmod(slot.y + step.y, 4))
	_frame.position = _at(slot) + Vector3(0, 0, 0.05)
	if not busy:
		_screen.text = "%s%d" % ["ABCD"[slot.y], slot.x + 1]
	var number := snack_at(slot)
	_station.say_hint("%s          %s" % [SNACKS[number].name if number < 8 else "Nothing", HINT])


func _idle_screen() -> void:
	_screen.text = "CREDIT .52"


func _press_key() -> void:
	var key := box(Vector3(0.032, 0.022, 0.004), Vector3(0.335 + (slot.x % 3 - 1) * 0.042, 1.455 - slot.y * 0.034, FRONT + 0.009), "#ffd08a g1.2")
	await get_tree().create_timer(0.15, false).timeout
	key.queue_free()


func _on_take(player: Player) -> void:
	if tray.is_empty():
		sound("click", TRAY, -6.0, 0.6)
		return
	var number: int = tray.pop_back()
	var snack: Dictionary = SNACKS[number] if number < 8 else SANDWICH
	var held := Held.new(StringName("snack:%d" % number), snack.name, Vector3(0.1, 0.13, 0.03))
	var front := MeshInstance3D.new()
	front.mesh = _front(number)
	front.position.y = 0.0675
	held.add_child(front)
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.2, -0.25, 0)), Vector3(0.18, -0.24, -0.45))
	held.mass = 0.06
	held.verb = "Eat"
	held.data = {"bites": 0}
	held.on_use = func(eater: Player) -> void:
		var bite: int = held.data.bites
		held.data.bites = bite + 1
		Sounds.play(eater.camera, "bite", Vector3(0, -0.1, -0.3), -80.0 if number == 1 else -8.0, 1.1)
		Captions.say(eater, snack.bites[mini(bite, 1)])
		front.scale = Vector3(1.0, 0.62 if bite == 0 else 0.3, 1.0)
		front.position.y = 0.0675 * front.scale.y
		if bite >= 1:
			Hands.of(eater).discard()
	Hands.of(player).take(held)
	sound("click", TRAY, -8.0, 0.7)
	_show_tray()


func _show_tray() -> void:
	for old: Node in _in_tray.get_children():
		old.queue_free()
	for i: int in tray.size():
		var lying := part(_front(tray[i]), Vector3(i * 0.05 - 0.08, 0.012 + i * 0.012, 0.0), _in_tray)
		lying.rotation = Vector3(-1.45, 0.3 - i * 0.35, 0)
	var top: int = tray[-1] if not tray.is_empty() else -1
	_take.prompt = "Push the flap" if top < 0 else "Take the " + (SNACKS[top].name if top < 8 else "sandwich").to_lower()


static func _at(place: Vector2i) -> Vector3:
	return WINDOW + Vector3((place.x - 1.5) * ACROSS, (1.5 - place.y) * DOWN, 0)


## One mesh for all sixteen packets, so the window draws in one go.
func _fronts() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in 4:
		for column: int in 4:
			if snack_at(Vector2i(column, row)) == 8:
				continue
			for deep: int in 2:
				tool.append_from(_front(snack_at(Vector2i(column, row))), 0, Transform3D(Basis.IDENTITY, _at(Vector2i(column, row)) + Vector3(0, 0, -0.07 * deep)))
	tool.set_material(_paper())
	return tool.commit()


var _paper_material: StandardMaterial3D
func _paper() -> StandardMaterial3D:
	if _paper_material == null:
		_paper_material = _art.material(0.35)
		_paper_material.roughness = 0.35
	return _paper_material


## A puffed packet with one cell of the picture on it.
func _front(number: int) -> ArrayMesh:
	const N := 6
	var size := Vector2(0.1, 0.135)
	var corner := Vector2(number % 3, number / 3) / 3.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		var order: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]
		if side < 0.0:
			order.reverse()
		for i: int in N:
			for j: int in N:
				for step: Vector2i in order:
					var uv := Vector2(i + step.x, j + step.y) / N
					var puff := pow(sin(PI * uv.x) * sin(PI * uv.y), 0.5) * 0.014
					tool.set_uv(corner + uv / 3.0)
					tool.set_normal(Vector3((uv.x - 0.5) * 0.7, (0.5 - uv.y) * 0.5, side).normalized())
					tool.add_vertex(Vector3((uv.x - 0.5) * size.x, (0.5 - uv.y) * size.y, puff * side))
	tool.set_material(_paper())
	return tool.commit()


func _make_art() -> void:
	_art = BackRoomArt.add(self, CELL * 3, Vector2.ONE * 0.01, Vector3(0, 1.0, -0.1), func(canvas: Control) -> void:
		for i: int in 9:
			var snack: Dictionary = SNACKS[i] if i < 8 else SANDWICH
			var at := Vector2(i % 3, i / 3) * Vector2(CELL)
			var paper := Color(String(snack.paper))
			var ink := Color(String(snack.ink))
			canvas.draw_rect(Rect2(at, CELL), paper)
			canvas.draw_rect(Rect2(at, Vector2(CELL.x, 14)), paper.darkened(0.25))
			canvas.draw_rect(Rect2(at + Vector2(0, CELL.y - 14), Vector2(CELL.x, 14)), paper.darkened(0.25))
			if i == 8:
				BackRoomArt.write(canvas, "for you", at + Vector2(80, 100), 40, ink, "hand")
				continue
			var middle := at + Vector2(80, 128)
			match i % 4: # A plain shape for each brand.
				0:
					for ring_x: float in [-20.0, 20.0]:
						canvas.draw_arc(middle + Vector2(ring_x, 0), 20, 0, TAU, 24, ink, 7)
				1:
					canvas.draw_circle(middle, 32, ink)
					canvas.draw_circle(middle + Vector2(12, -8), 28, paper)
				2:
					for bar: int in 4:
						canvas.draw_rect(Rect2(middle + Vector2(-34 + bar * 18, -26), Vector2(12, 52)), ink)
				3:
					canvas.draw_colored_polygon([middle + Vector2(0, -34), middle + Vector2(36, 26), middle + Vector2(-36, 26)], ink)
			var name_words := String(snack.name).to_upper().split(" ")
			for line: int in name_words.size():
				BackRoomArt.write(canvas, name_words[line], at + Vector2(80, 42 + line * 30 + (15 if name_words.size() == 1 else 0)), 27, ink, "round"), 0.0)
	_art.picture().hide()
