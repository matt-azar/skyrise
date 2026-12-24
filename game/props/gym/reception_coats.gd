extends Prop
## Coat hooks. Two things hang there, and either can be worn out to the rain
## that never comes in. Anything small the player carries can be hung up too.

const COATS: Array[Array] = [[1, "Raincoat", "#e3b53a r0.45", "Two ticket stubs and a rubber duck's receipt."], [4, "Track top", "#1f57b8 r0.8", "LAPWING across the back. The pocket has a whistle's worth of lint."]]

var gone: Array = []

var _shapes: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in COATS.size():
		var at := Vector3(-0.63 + int(COATS[i][0]) * 0.21, 1.62, 0.1)
		var coat := pivot(at)
		part(_coat_mesh(COATS[i][2], i == 1), Vector3.ZERO, coat)
		_shapes.append(coat)
		_handles.append(handle("", Vector3(0.42, 0.9, 0.2), at + Vector3(0, -0.42, 0.02), func(player: Player) -> void: _use(i, player)))
	_show()


func capture() -> Variant:
	return gone


func restore(state: Variant) -> void:
	gone = (state as Array).map(func(i: Variant) -> int: return int(i))
	_show()


func _show() -> void:
	for i: int in COATS.size():
		var title := String(COATS[i][1]).to_lower()
		_shapes[i].visible = i not in gone
		_handles[i].prompt = ("Hang up the " if i in gone else "Take the ") + title


func _use(i: int, player: Player) -> void:
	sound("rustle", _shapes[i].position, -10.0)
	if i in gone:
		if Hands.has(self, "gym_coat:%d" % i):
			Hands.of(player).discard()
		gone.erase(i)
	else:
		gone.append(i)
		var coat := Held.new(StringName("gym_coat:%d" % i), COATS[i][1], Vector3(0.4, 0.12, 0.3))
		coat.pose = Transform3D(Basis.IDENTITY, Vector3(0.22, -0.42, -0.55))
		var folded := BowlingAssembly.new()
		for fold: int in 3:
			folded.rounded(Vector3(0.36 - fold * 0.02, 0.035, 0.26 - fold * 0.02), 0.016, Vector3(0, 0.02 + fold * 0.032, 0), COATS[i][2], Vector3(0, fold * 3.0, 0))
		part(folded.build(), Vector3.ZERO, coat)
		coat.verb = "Check the pockets"
		var says: String = COATS[i][3]
		coat.on_use = func(by: Player) -> void: Captions.say(by, says)
		Hands.of(player).take(coat)
	_show()


## Cloth hanging from a hook: a folded outline around a drooping middle.
func _coat_mesh(color: String, short: bool) -> Mesh:
	var made := BowlingAssembly.new()
	var long := 0.62 if short else 0.95
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 12
	var sides := 28
	for ring: int in rings:
		for side: int in sides:
			var corners: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var down := float(ring + step.y) / rings
				var angle := TAU * (side + step.x) / sides
				var wide := lerpf(0.05, 0.19, smoothstep(0.0, 0.22, down)) + 0.025 * down
				var fold := 1.0 + 0.12 * down * sin(angle * 6.0 + down * 2.0)
				corners.append(Vector3(sin(angle) * wide * fold, -down * long + 0.02, cos(angle) * wide * 0.42 * fold + 0.01))
			for i: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[i])
	tool.index()
	tool.generate_normals()
	var body := tool.commit()
	made.add(body, Vector3.ZERO, color)
	for side: float in [-1.0, 1.0]: # Sleeves
		made.tube([Vector3(side * 0.13, -0.12, 0.03), Vector3(side * 0.2, -0.3, 0.05), Vector3(side * 0.205, -0.62, 0.06)], 0.042, color, 10)
	if short:
		for i: int in 2:
			made.tube([Vector3(-0.178, -0.26 - i * 0.035, 0.052), Vector3(-0.09, -0.262 - i * 0.035, 0.094), Vector3(0, -0.264 - i * 0.035, 0.104), Vector3(0.09, -0.262 - i * 0.035, 0.094), Vector3(0.178, -0.26 - i * 0.035, 0.052)], 0.008, [GymClub.WHITE, GymClub.ORANGE][i], 6)
	else:
		for i: int in 4:
			made.ball(Vector3.ONE * 0.02, Vector3(0.012, -0.25 - i * 0.16, 0.105 + i * 0.003), GymClub.INK)
	return made.build()
