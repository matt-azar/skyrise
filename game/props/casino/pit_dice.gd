class_name CasinoPitDice
## What the pit's dice have in common: their look, how to read them, and a pair to carry.

const SIZE := 0.026
## Which way each face looks on an unturned die, from one to six. Opposite faces add up to seven.
const FACES: Array[Vector3] = [Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]
const PIPS: Array[Array] = [
	[Vector2.ZERO], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2.ZERO, Vector2(-1, 1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1)],
]
## Name, body and pips of each pair in the pit boss's drawer.
const KINDS: Dictionary[String, Array] = {
	"red": ["Red dice", "#b3202a r0.12", "#f7efdc r0.5"],
	"turquoise": ["Turquoise dice", "#1f8f8a r0.12", "#f7efdc r0.5"],
	"ivory": ["Ivory dice, a little warm", "#e8dcbc r0.3", "#1a171b r0.5"],
}
const LOADED := "ivory"

static var _meshes: Dictionary[String, ArrayMesh] = {}


static func mesh(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		var paint: Array = KINDS[kind]
		var made := Shapes.loose(Blocks.rounded_mesh(Vector3.ONE * SIZE, SIZE * 0.1, "#ffffff"))
		var body := SurfaceTool.new()
		body.append_from(made, 0, Transform3D.IDENTITY)
		body.set_material(Blocks.material(paint[1]))
		var pips := SurfaceTool.new()
		var pip := Shapes.lathe(PackedVector2Array([Vector2(SIZE * 0.095, 0), Vector2(SIZE * 0.09, 0.0003), Vector2(0.0001, 0.0003)]), null, 9)
		for face: int in 6:
			var turn := Basis(Quaternion(Vector3.UP, FACES[face])) if face != 5 else Basis(Vector3.RIGHT, PI)
			for at: Vector2 in PIPS[face]:
				pips.append_from(pip, 0, Transform3D(turn, turn * Vector3(at.x * SIZE * 0.27, SIZE / 2.0, at.y * SIZE * 0.27)))
		pips.set_material(Blocks.material(paint[2]))
		_meshes[kind] = pips.commit(body.commit())
	return _meshes[kind]


## The number on top of a die turned like this.
static func read(turned: Basis) -> int:
	var best := 0
	for face: int in 6:
		if (turned * FACES[face]).y > (turned * FACES[best]).y:
			best = face
	return best + 1


## How flat it lies: 1 is flat on a side.
static func flat(turned: Basis) -> float:
	return FACES.reduce(func(most: float, way: Vector3) -> float: return maxf(most, (turned * way).y), 0.0)


## A turn that puts this number on top, and as near to `like` as it can be.
static func showing(number: int, like := Basis.IDENTITY) -> Basis:
	var up := like * FACES[number - 1]
	return (Basis(Quaternion(up, Vector3.UP)) * like).orthonormalized() if up.y > -0.999 else Basis(Vector3.RIGHT, PI) * like


static func pair(kind: String) -> Held:
	var held := Held.new(StringName("casino_pit_dice:" + kind), KINDS[kind][0], Vector3(0.07, SIZE, SIZE))
	held.verb = "Roll them in your palm"
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.12, -0.16, -0.42))
	var dice: Array[MeshInstance3D] = []
	for i: int in 2:
		var die := MeshInstance3D.new()
		die.mesh = CasinoPitDice.mesh(kind)
		die.position = Vector3(-0.018 + i * 0.037, SIZE / 2.0, 0.004 * i)
		die.basis = showing(3 + i) * Basis.from_euler(Vector3(0.25, 0.5 + i, 0))
		held.add_child(die)
		dice.append(die)
	held.on_use = func(player: Player) -> void:
		var spots: Array[int] = [randi_range(1, 6), randi_range(1, 6)]
		if kind == LOADED and randf() < 0.7:
			spots = [6, 5]
		for i: int in 2:
			dice[i].basis = Basis.from_euler(Vector3(0.45, 0.3 - i * 0.5, 0)) * showing(spots[i])
		Sounds.play(player, "casino_pit_dice_shake", Vector3(0, 1.3, 0), -10.0)
		Captions.say(player, "%d and %d.%s" % [spots[0], spots[1], " Again." if spots == [6, 5] and kind == LOADED else ""], 2.5)
	return held
