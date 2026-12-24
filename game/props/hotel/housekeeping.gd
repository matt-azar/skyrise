class_name HotelHousekeeping
extends HotelStory
## The cart in 2406, left in the middle of a job. Fold the towels, stock the
## cart, make the bed, straighten the picture, and tick it all off.

## How many of each belong on the cart, where the box of them is and where they go.
const STOCK: Array[Array] = [
	["soap", 6, Vector3(-0.3, 0.945, 0.13), Vector3(0.05, 0.0, 0.034), Vector3(0.052, 0.022, 0.034), "#e6d8b8 r0.5"],
	["bottle", 6, Vector3(-0.3, 0.965, -0.02), Vector3(0.05, 0.0, 0.05), Vector3(0.03, 0.075, 0.03), "#6a9a88 r0.15 a0.8"],
	["roll", 4, Vector3(0.0, 0.31, 0.02), Vector3(0.13, 0.0, 0.0), Vector3(0.11, 0.1, 0.11), "#f0ece2 r0.9"],
]
const TOWELS := 6

## The picture hangs here, from the cart.
@export var picture_at := Vector3(1.93, 1.95, -0.7)
@export var picture_yaw := -90.0
## The chair with the clean washing on it, from the cart.
@export var basket_at := Vector3(1.5, 0, -0.7)

var _stock: Array[Array] = []
var _crumpled: Array[Node3D] = []
var _folded: Array[Node3D] = []
var _ticks: Array[Label3D] = []
var _picture: Node3D
var _busy := false
var _mint: Node3D
var _fills: Array[Interactable] = []
var _fold: Interactable


func _ready() -> void:
	for kind: int in STOCK.size():
		var facts := STOCK[kind]
		var row: Array[Node3D] = []
		for i: int in int(facts[1]):
			var size: Vector3 = facts[4]
			var at: Vector3 = facts[2] + Vector3(facts[3].x * (i % 3 if kind < 2 else i) - (0.0 if kind < 2 else 0.2), 0, facts[3].z * (i / 3) if kind < 2 else 0.0)
			var piece: MeshInstance3D
			if kind == 0:
				piece = rounded(size, 0.008, at, facts[5])
				box(Vector3(size.x + 0.0005, 0.008, size.z + 0.0005), Vector3.ZERO, "hotel_velvet_green", piece)
			elif kind == 1:
				piece = cylinder(size.x / 2.0, size.y, at, facts[5])
				cylinder(0.009, 0.018, Vector3(0, size.y / 2.0 + 0.009, 0), "hotel_gold", piece)
			else:
				piece = cylinder(size.x / 2.0, size.y, at, facts[5])
				cylinder(0.02, size.y + 0.002, Vector3.ZERO, "#8a7458 r0.9", piece)
			row.append(piece)
		_stock.append(row)
		_fills.append(handle(["Put out soap", "Put out bath oil", "Stack paper rolls"][kind], [Vector3(0.2, 0.08, 0.12), Vector3(0.2, 0.1, 0.12), Vector3(0.62, 0.2, 0.38)][kind],
				[Vector3(-0.25, 0.95, 0.15), Vector3(-0.25, 0.97, 0.0), Vector3(0, 0.33, 0.03)][kind], func(_by: Player) -> void: _fill(kind)))
	for i: int in TOWELS:
		var heap := pivot(basket_at + Vector3(-0.1 + (i % 2) * 0.2, 0.44 + (i / 2) * 0.07, 0.02 * (i % 3)))
		for lump: int in 3:
			part(Shapes.sphere(Vector3(0.24 - lump * 0.04, 0.11, 0.2), Blocks.material("hotel_linen")), Vector3(0.04 * (lump - 1), 0.02 * lump, 0.03 * (lump % 2)), heap).rotation = Vector3(0.2 * lump, i + lump * 1.3, 0.15)
		_crumpled.append(heap)
		var neat := pivot(Vector3(0.12, 0.615 + i * 0.042, 0.0))
		rounded(Vector3(0.36, 0.038, 0.26), 0.014, Vector3.ZERO, "hotel_linen", neat)
		box(Vector3(0.361, 0.006, 0.03), Vector3(0, 0, 0.07), "#b9975a r0.6", neat)
		_folded.append(neat)
	_fold = handle("Fold a towel", Vector3(0.56, 0.36, 0.5), basket_at + Vector3(0, 0.52, 0), func(_by: Player) -> void: _fold_one())
	var hook := pivot(picture_at)
	hook.rotation.y = deg_to_rad(picture_yaw)
	_picture = pivot(Vector3.ZERO, hook)
	box(Vector3(0.62, 0.48, 0.025), Vector3(0, -0.24, 0.013), "hotel_gold", _picture)
	sheet(Vector2(0.56, 0.42), picture("jigsaw.jpg"), Vector3(0, -0.24, 0.027), _picture)
	handle("Straighten the picture", Vector3(0.62, 0.48, 0.05), Vector3(0, -0.24, 0.03), func(_by: Player) -> void:
		if count("straight") == 0:
			kept["straight"] = 1
			create_tween().tween_property(_picture, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
			sound("click", picture_at, -20.0, 0.7)
			_check()
		else:
			Captions.say(self, "It is straight."), _picture)
	_add_list()
	_mint = pivot(Vector3(0.28, 0.925, 0.12))
	cylinder(0.05, 0.006, Vector3.ZERO, "hotel_china", _mint)
	rounded(Vector3(0.03, 0.01, 0.03), 0.003, Vector3(0, 0.008, 0), "hotel_gold", _mint)
	handle("Take the mint", Vector3(0.12, 0.06, 0.12), Vector3(0, 0.02, 0), func(by: Player) -> void:
		kept["mint"] = 2
		_mint.hide()
		_mint.process_mode = Node.PROCESS_MODE_DISABLED
		Sounds.play(by, "hotel_crunch", Vector3(0, 1.5, 0), -16.0, 1.3)
		Captions.say(self, "You ate the peppermint."), _mint)
	begin_story()
	_show_kept()


## The checklist hangs from the cart's handle.
func _add_list() -> void:
	var board := pivot(Vector3(0.02, 0.77, 0.262))
	board.rotation.x = -0.08
	box(Vector3(0.2, 0.27, 0.008), Vector3.ZERO, "hotel_walnut", board)
	box(Vector3(0.18, 0.24, 0.002), Vector3(0, -0.008, 0.005), "#efe6cc r0.8", board)
	box(Vector3(0.06, 0.02, 0.014), Vector3(0, 0.125, 0.005), "hotel_brass", board)
	words("ROOM 2406", 0.018, Vector3(0, 0.092, 0.0065), Color("5a1420"), "deco", board)
	var lines: Array[String] = ["Bed made", "Towels folded", "Soap", "Bath oil", "Paper", "Picture straight"]
	for i: int in lines.size():
		var y := 0.062 - i * 0.029
		var line := words(lines[i], 0.017, Vector3(-0.05, y, 0.0065), Color("2a2622"), "typed", board)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.offset.x = 0
		var tick := words("X", 0.026, Vector3(-0.07, y, 0.007), Color("a03028"), "hand", board)
		_ticks.append(tick)


func done(i: int) -> bool:
	match i:
		0:
			var bed := _bed()
			return bed == null or int(bed.get(&"state")) == 1
		1:
			return count("towels") >= TOWELS
		5:
			return count("straight") > 0
	return count("stock%d" % (i - 2)) >= int(STOCK[i - 2][1])


## The bed is its own prop, which remembers whether it is made.
func _bed() -> Node3D:
	for other: Node in get_tree().get_nodes_in_group(HotelBed.GROUP):
		if (other as HotelBed).room == number:
			return other as Node3D
	return null


func _show_kept() -> void:
	for kind: int in STOCK.size():
		for i: int in _stock[kind].size():
			(_stock[kind][i] as Node3D).visible = i < count("stock%d" % kind)
		_fills[kind].enabled = count("stock%d" % kind) < int(STOCK[kind][1])
	for i: int in TOWELS:
		_crumpled[i].visible = i < TOWELS - count("towels")
		_folded[i].visible = i < count("towels")
	_fold.collision_layer = Interactable.LAYER if count("towels") < TOWELS else 0
	_picture.rotation.z = 0.0 if count("straight") > 0 else 0.11
	_mint.visible = count("mint") == 1
	_mint.process_mode = Node.PROCESS_MODE_INHERIT if _mint.visible else Node.PROCESS_MODE_DISABLED
	for i: int in _ticks.size():
		_ticks[i].visible = done(i)


func _entered(_visit: bool) -> void:
	if count("finished") > 0 and count("mint") == 0:
		kept["mint"] = 1
	_show_kept()


func _look() -> void:
	super()
	if inside and not _ticks[0].visible and done(0): # The bed was made just now.
		_check()


func _fill(kind: int) -> void:
	if _busy:
		return
	_busy = true
	var piece: Node3D = _stock[kind][count("stock%d" % kind)]
	tally("stock%d" % kind)
	_drop(piece, Vector3(0, 0.18, 0.06), "click", 1.0 - kind * 0.15)


func _fold_one() -> void:
	if _busy or count("towels") >= TOWELS:
		return
	_busy = true
	tally("towels")
	_crumpled[TOWELS - count("towels")].hide()
	var neat := _folded[count("towels") - 1]
	neat.scale = Vector3(1.3, 2.5, 1.3)
	create_tween().tween_property(neat, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	_drop(neat, basket_at + Vector3(0, 0.25, 0.1) - neat.position + Vector3(0, neat.position.y, 0) * 0.6, "hotel_sheet", 1.5)


func _drop(piece: Node3D, from: Vector3, noise: String, pitch: float) -> void:
	var home := piece.position
	piece.position = home + from
	piece.show()
	sound(noise, home, -18.0, pitch + randf_range(-0.05, 0.05))
	var tween := create_tween()
	tween.tween_property(piece, "position", home, 0.45).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_busy = false
	_check()


## The bed is made without the cart, so its line is looked at here.
func _look() -> void:
	super()
	if inside and done(0) != _ticks[0].visible:
		_check()


func _check() -> void:
	for i: int in _ticks.size():
		if done(i) and not _ticks[i].visible:
			sound("hotel_scribble", Vector3(0, 0.8, 0.26), -20.0, 1.5)
	_show_kept()
	if count("finished") == 0 and range(_ticks.size()).all(func(i: int) -> bool: return done(i)):
		kept["finished"] = 1
		Facts.put("hotel.cleaned")
		sound("hotel_flourish", Vector3(0, 1, 0), -18.0)
		Captions.say(self, "Room 2406 is ready.", 4.0)
