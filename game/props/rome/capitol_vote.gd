class_name RomeCapitolVote
extends Prop
## A Senate vote. The player drops a white or a black pebble in the urn, twenty-two more
## follow from nowhere, and the urn is tipped out and counted. The motions are in
## data/julius_caesar/capitol_motions.json.

const FILE := "res://data/julius_caesar/capitol_motions.json"
const OTHERS := 22
const PEBBLE := Vector3(0.026, 0.017, 0.022)
const WHITE := "#d8d2c4 r0.45"
const BLACK := "#1d1b1c r0.35"

var motion := 0
## The last vote, or -1 when the motion is still open.
var ayes := -1
var counting := false

var _motions: Array
var _board: Label3D
var _verdict: Label3D
var _urn: Node3D
var _drop: Interactable
var _next: Interactable
var _whites: MultiMeshInstance3D
var _blacks: MultiMeshInstance3D


func _ready() -> void:
	_motions = Building.read_json(FILE).motions
	# The board: wax in a wooden frame, on the wall behind
	part(RomeCapitol.joined([
		[Blocks.rounded_mesh(Vector3(1.32, 0.78, 0.04), 0.01, "#3b271a r0.7"), Transform3D.IDENTITY],
		[Blocks.rounded_mesh(Vector3(1.2, 0.66, 0.02), 0.004, "#241d1b r0.35"), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.018))],
	]), Vector3(0, 1.72, -0.55))
	words("THE MOTION", 0.05, Vector3(0, 1.975, -0.515), Color("b8923f"), "serif_bold")
	_board = _writing(0.052, 1.83, Color("e6dcc0"))
	_verdict = _writing(0.042, 1.555, Color("d79a72"))
	for side: float in [-1.0, 1.0]:
		var heap := RandomNumberGenerator.new()
		heap.seed = 5
		var places: Array[Transform3D] = []
		for i: int in 26:
			var way := heap.randf() * TAU
			var out := heap.randf() * 0.085
			places.append(Transform3D(Basis.from_euler(Vector3(heap.randf(), way, heap.randf()) * 0.6), Vector3(0.7 * side + cos(way) * out, 0.838 + 0.02 * (1.0 - out / 0.085) + 0.012 * (i % 2), 0.12 + sin(way) * out)))
		add_child(_pebbles(places, WHITE if side < 0.0 else BLACK))
		handle("Take a white pebble: aye" if side < 0.0 else "Take a black pebble: no", Vector3(0.3, 0.16, 0.3), Vector3(0.7 * side, 0.87, 0.12), _take.bind(side < 0.0))
	_urn = pivot(Vector3(0, 0.8, -0.1))
	var outline: Array[Vector2] = [Vector2(0.06, 0), Vector2(0.065, 0.015), Vector2(0.035, 0.04), Vector2(0.09, 0.12), Vector2(0.115, 0.2), Vector2(0.1, 0.28), Vector2(0.055, 0.33), Vector2(0.055, 0.35), Vector2(0.075, 0.375), Vector2(0.066, 0.376), Vector2(0.045, 0.35), Vector2(0.045, 0.2), Vector2(0, 0.19)]
	lathe(outline, Vector3.ZERO, RomeCapitol.BRONZE, _urn)
	for side: float in [-1.0, 1.0]:
		var ear: Array[Vector3] = [Vector3(0.055 * side, 0.335, 0), Vector3(0.12 * side, 0.34, 0), Vector3(0.14 * side, 0.27, 0), Vector3(0.108 * side, 0.215, 0)]
		tube(ear, 0.009, RomeCapitol.BRONZE, _urn)
	_drop = handle("Drop your pebble in the urn", Vector3(0.32, 0.42, 0.28), Vector3(0, 1.0, -0.1), _cast)
	_next = handle("Turn up the next motion", Vector3(1.3, 0.62, 0.1), Vector3(0, 1.72, -0.5), func(_player: Player) -> void: _turn_up())
	_whites = _pebbles([], WHITE)
	_blacks = _pebbles([], BLACK)
	add_child(_whites)
	add_child(_blacks)
	remember()
	_show()


func _take(player: Player, white: bool) -> void:
	var held := Held.new(&"rome_pebble:white" if white else &"rome_pebble:black", "White pebble" if white else "Black pebble", Vector3(0.05, 0.03, 0.05))
	var mesh := MeshInstance3D.new()
	mesh.mesh = Shapes.sphere(PEBBLE * 1.3, Blocks.material(WHITE if white else BLACK), 14)
	mesh.position.y = 0.012
	held.add_child(mesh)
	held.data = {"white": white}
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.1, -0.11, -0.3))
	Hands.of(player).take(held)
	sound("rome_capitol_pebble", Vector3(0.0, 0.9, 0.1), -16.0, 1.3)


func _cast(player: Player) -> void:
	if counting:
		return
	if ayes >= 0:
		Captions.say(self, "This motion has been voted on. Turn up the next one.", 3.0)
		return
	var hands := Hands.of(player)
	if hands.item == null or not String(hands.item.id).begins_with("rome_pebble"):
		Captions.say(self, "Take a pebble first. White is aye, black is no.", 3.0)
		return
	var white: bool = hands.item.data.white
	hands.discard()
	_count(white)


## The player's pebble, and then everybody else's.
func _count(white: bool) -> void:
	counting = true
	_verdict.text = ""
	sound("rome_capitol_pebble", _urn.position + Vector3(0, 0.3, 0), -4.0)
	await _wait(1.1)
	for i: int in OTHERS:
		sound("rome_capitol_pebble", _urn.position + Vector3(0, 0.3, 0), randf_range(-13.0, -7.0), randf_range(0.88, 1.2))
		await _wait(0.34 * pow(0.9, i) + 0.05)
	await _wait(0.9)
	var tip := create_tween().set_trans(Tween.TRANS_SINE)
	tip.tween_property(_urn, ^"transform", Transform3D(Basis(Vector3.RIGHT, 1.9), Vector3(0, 1.12, -0.14)), 0.5)
	tip.tween_callback(func() -> void: sound("rome_capitol_pour", Vector3(0, 0.85, 0.15), -3.0))
	tip.tween_interval(0.35)
	tip.tween_callback(func() -> void:
		counting = false
		ayes = int(_motions[motion].ayes) + (1 if white else 0)
		_show(white))
	tip.tween_interval(0.5)
	tip.tween_property(_urn, ^"transform", Transform3D(Basis.IDENTITY, Vector3(0, 0.8, -0.1)), 0.6)


func _turn_up() -> void:
	if counting:
		return
	if ayes < 0:
		Captions.say(self, "This one has not been voted on.", 2.5)
		return
	motion = (motion + 1) % _motions.size()
	ayes = -1
	sound("page", Vector3(0, 1.7, -0.5), -8.0, 0.9)
	_show()


func _show(white := false) -> void:
	_board.text = _motions[motion].text
	_next.enabled = true
	if ayes < 0:
		_verdict.text = "Not yet voted."
		_verdict.modulate = Color("8f8471")
		_lay(_whites, 0, -1.0)
		_lay(_blacks, 0, 1.0)
		return
	var mine: bool = white or ayes > int(_motions[motion].ayes)
	_verdict.text = "Aye %d.  No %d.\n%s" % [ayes, OTHERS + 1 - ayes, _motions[motion]["aye" if mine else "no"]]
	_verdict.modulate = Color("d79a72")
	_lay(_whites, ayes, -1.0)
	_lay(_blacks, OTHERS + 1 - ayes, 1.0)


## Rows of pebbles on their half of the tray, counted from the middle out.
func _lay(pile: MultiMeshInstance3D, count: int, side: float) -> void:
	pile.multimesh.instance_count = count
	for i: int in count:
		var along := i / 5
		var spot := Vector3(side * (0.06 + along * 0.043), 0.8 + 0.03 + PEBBLE.y / 2.0, 0.02 + (i % 5) * 0.068)
		pile.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4), spot + Vector3(0.006 * sin(i * 3.1), 0, 0.008 * cos(i * 5.3))))


func _pebbles(places: Array[Transform3D], color: String) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Shapes.sphere(PEBBLE * 1.25, Blocks.material(color), 10)
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


func _writing(height: float, y: float, color: Color) -> Label3D:
	var label := words("", height, Vector3(0, y, -0.515), color, "serif")
	label.width = 1.1 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -6.0
	return label


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func capture() -> Dictionary:
	return {"motion": motion, "ayes": ayes}


func restore(state: Dictionary) -> void:
	motion = posmod(int(state.get("motion", 0)), _motions.size())
	ayes = int(state.get("ayes", -1))
	_show()
