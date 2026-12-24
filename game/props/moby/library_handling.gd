extends Prop
## A jaw that works, a tooth to carry about and a blade of whalebone to play, on
## an open tray.

const TOP := 0.87
const TOOTH := Vector3(0.0, TOP + 0.03, 0.05)
const BLADES := 9
## A thumb along the edge plays the next note: the start of a whaling song's tune
## of our own, in half-steps.
const TUNE: Array[int] = [0, 4, 7, 7, 9, 7, 4, 2, 0, 2, 4, 0]

var _jaw: Node3D
var _tooth: Node3D
var _tooth_handle: Interactable
var _blades: Array[MeshInstance3D] = []
var _note := 0
var _tween: Tween


func _ready() -> void:
	_jaw = pivot(Vector3(-0.72, TOP + 0.07, 0.0))
	part(_jaw_mesh(-1.0), Vector3.ZERO, _jaw)
	part(_jaw_mesh(1.0), Vector3(-0.72, TOP + 0.075, 0.0))
	handle("Work the jaw", Vector3(0.66, 0.3, 0.42), Vector3(-0.45, TOP + 0.13, 0), func(_player: Player) -> void: _bite())
	_tooth = pivot(TOOTH)
	part(_tooth_mesh(), Vector3.ZERO, _tooth)
	_tooth_handle = handle("Pick up the tooth", Vector3(0.16, 0.24, 0.2), TOOTH + Vector3(0, 0.08, 0), _take)
	for i: int in BLADES:
		var blade := part(_blade(i), Vector3(0.36 + i * 0.075, TOP + 0.035, -0.02))
		_blades.append(blade)
	handle("Run a thumb along the whalebone", Vector3(0.72, 0.6, 0.3), Vector3(0.66, TOP + 0.3, 0), func(_player: Player) -> void: _play())


func _bite() -> void:
	if _tween != null and _tween.is_running():
		return
	sound("moby_library_jaw", _jaw.position, -6.0)
	_tween = create_tween()
	_tween.tween_property(_jaw, "rotation:z", 0.5, 0.5).set_trans(Tween.TRANS_SINE)
	_tween.tween_interval(0.25)
	_tween.tween_property(_jaw, "rotation:z", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _take(player: Player) -> void:
	if not _tooth.visible:
		if Hands.has(self, "whale_tooth"):
			Hands.of(player).discard()
			_put_back()
			return
		Captions.say(self, "There is already a tooth in the case.")
		return
	var held := Held.new(&"whale_tooth", "Whale's tooth", Vector3(0.09, 0.2, 0.09))
	held.verb = "Weigh it"
	held.mass = 1.2
	held.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.4, -0.25)), Vector3(0.2, -0.32, -0.5))
	held.on_use = func(_by: Player) -> void: Captions.say(held, "It weighs about two pounds. A sperm whale has some forty-two of them.")
	var mesh := MeshInstance3D.new()
	mesh.mesh = _tooth_mesh()
	held.add_child(mesh)
	Hands.of(player).take(held)
	_tooth.hide()
	_tooth_handle.prompt = "Put the tooth back"
	sound("moby_library_ivory", TOOTH, -8.0)
	held.tree_exited.connect(func() -> void: # Thrown away, not only put down.
		if held.is_queued_for_deletion() and is_inside_tree():
			_put_back())


func _put_back() -> void:
	_tooth.show()
	_tooth_handle.prompt = "Pick up the tooth"
	sound("moby_library_ivory", TOOTH, -8.0, 0.9)


func _play() -> void:
	var i := _note % BLADES
	var pitch := pow(2.0, TUNE[_note % TUNE.size()] / 12.0)
	_note += 1
	sound("moby_library_baleen", Vector3(0.36 + i * 0.075, TOP + 0.3, 0), -6.0, pitch)
	var tween := create_tween()
	tween.tween_property(_blades[i], "rotation:x", 0.07, 0.05)
	tween.tween_property(_blades[i], "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Half of a small jaw: a narrow fork of bone with teeth. -1 is the upper half.
static func _jaw_mesh(way: float) -> ArrayMesh:
	var bone := "#ddd2b8 r0.5"
	var pieces: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		var bar := PackedVector3Array([Vector3(0, 0, side * 0.15), Vector3(0.12, 0.0, side * 0.11), Vector3(0.24, 0, side * 0.04), Vector3(0.4, 0, side * 0.024), Vector3(0.58, 0.0, side * 0.018)])
		pieces.append([Shapes.tube(bar, 0.021, Blocks.material(bone), 9), Vector3(0, -way * 0.012, 0)])
		for i: int in 9:
			var tooth := Ironwork.spun([Vector2(0.0, 0), Vector2(0.0085, 0), Vector2(0.006, 0.022), Vector2(0.0, 0.036)] as Array[Vector2], "#efe6cf r0.3", 7)
			if way > 0.0 or i % 2 == 0: # Under, there are teeth. Over, mostly sockets.
				pieces.append([tooth, Transform3D(Basis.from_scale(Vector3(1, -way if way < 0.0 else 1.0, 1)), Vector3(0.24 + i * 0.038, 0.004 * way, side * 0.028))])
	if way < 0.0:
		for piece: Array in pieces:
			var place: Transform3D = piece[1] if piece[1] is Transform3D else Transform3D(Basis.IDENTITY, piece[1])
			piece[1] = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.05, 0)) * place
	else:
		for piece: Array in pieces:
			var place: Transform3D = piece[1] if piece[1] is Transform3D else Transform3D(Basis.IDENTITY, piece[1])
			piece[1] = Transform3D(Basis.IDENTITY, Vector3(0, -0.045, 0)) * place
	return Ironwork.join(pieces)


static func _tooth_mesh() -> ArrayMesh:
	var rings: Array[Array] = []
	for i: int in 9:
		var t := i / 8.0
		rings.append([t * 0.19, 0.03 + 0.05 * t * t, 0.036 * sqrt(1.0 - t * 0.98) * (0.8 + 0.6 * t * (1.0 - t)), 0.029 * sqrt(1.0 - t * 0.98)])
	return Ironwork.join([[MobyLibraryShapes.loft(rings, "#e8dcc0 r0.3", 14), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.05, 0.0, 0))]], "moby_library_tooth")


## One slat of whalebone with its fringe, standing in a slot.
static func _blade(i: int) -> ArrayMesh:
	var tall := 0.5 + 0.06 * sin(i / 8.0 * PI)
	var pieces: Array[Array] = [[Shapes.prism(PackedVector2Array([Vector2(-0.055, 0), Vector2(0.055, 0), Vector2(0.03, tall * 0.6), Vector2(-0.03, tall), Vector2(-0.055, tall)]), 0.005, Blocks.material("#3b3329 r0.35")), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)]]
	for k: int in 9:
		var y := tall * (0.06 + 0.075 * k)
		var z := -(0.055 - 0.025 * y / (tall * 0.6))
		pieces.append([Ironwork.rod(Vector3(0, y, z), Vector3(0.004 * (k % 3 - 1), y + 0.045, z - 0.03), 0.0014, "#8f7a55 r0.95", 4), Vector3.ZERO])
	return Ironwork.join(pieces)
