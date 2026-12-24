extends Prop
## Coat hooks in the passage: two coats and a hat, with things in their pockets.

const COATS: Array[Array] = [
	[0, "White coat", "#e9e6dc r0.9", ["A thermometer case, a peppermint, and a list: 1. Glasses. 2. The other glasses.", "E. Farrow, on the collar. The pen has leaked."]],
	[2, "Blue coat", "#1f3a86 r0.95", ["A bus ticket, and half a sandwich, wrapped with care.", "A note to himself: Wake up, Cass."]],
	[4, "Hat", "#3a332c r0.95", ["A card in the band: IN AN EMERGENCY, RETURN HAT."]],
]

var _gone: Array[int] = []
var _shapes: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in COATS.size():
		var at := Vector3(-0.5 + int(COATS[i][0]) * 0.2, 1.645, 0.09)
		var coat := pivot(at)
		part(_hat() if i == 2 else _coat(COATS[i][2]), Vector3.ZERO, coat)
		_shapes.append(coat)
		var size := Vector3(0.3, 0.3, 0.26) if i == 2 else Vector3(0.38, 0.95, 0.22)
		_handles.append(handle("", size, at + Vector3(0, 0.02 if i == 2 else -0.44, 0.03), func(player: Player) -> void: _use(i, player)))
	_show()


func _show() -> void:
	for i: int in COATS.size():
		_shapes[i].visible = i not in _gone
		_handles[i].prompt = ("Hang up the " if i in _gone else "Take the ") + String(COATS[i][1]).to_lower()


func _use(i: int, player: Player) -> void:
	sound("hotel_coat", _shapes[i].position, -10.0)
	if i in _gone:
		if Hands.has(self, "hospital_front_coat:%d" % i):
			Hands.of(player).discard()
		_gone.erase(i)
	else:
		_gone.append(i)
		Hands.of(player).take(_carried(i))
	_show()


func _carried(i: int) -> Held:
	var held := Held.new(StringName("hospital_front_coat:%d" % i), COATS[i][1], Vector3(0.36, 0.12, 0.28))
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.42, -0.55))
	if i == 2:
		part(_hat(), Vector3(0, 0.05, 0), held)
		held.verb = "Look in the band"
	else:
		var folded := BowlingAssembly.new()
		for fold: int in 3:
			folded.rounded(Vector3(0.36 - fold * 0.02, 0.035, 0.26 - fold * 0.02), 0.016, Vector3(0, 0.02 + fold * 0.032, 0), COATS[i][2], Vector3(0, fold * 3.0, 0))
		part(folded.build(), Vector3.ZERO, held)
		held.verb = "Check the pockets"
	var says: Array = COATS[i][3]
	held.data["looked"] = 0
	held.on_use = func(by: Player) -> void:
		Captions.say(by, says[int(held.data.looked) % says.size()])
		held.data.looked = int(held.data.looked) + 1
	return held


func _hat() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.09, 0), Vector2(0.155, 0.006), Vector2(0.16, 0.012), Vector2(0.1, 0.012), Vector2(0.094, 0.09), Vector2(0.075, 0.108), Vector2(0, 0.1)], Vector3(0, -0.02, 0.02), COATS[2][2], Vector3(24, 0, 0), 26)
	made.lathe([Vector2(0.1005, 0), Vector2(0.1, 0.022)], Vector3(0, -0.004, 0.025), "#17307f r0.8", Vector3(24, 0, 0), 26)
	return made.build()


## Cloth hanging from a hook, with a collar, lapels and pockets.
func _coat(color: String) -> Mesh:
	var made := BowlingAssembly.new()
	const LONG := 0.98
	const RINGS := 12
	const SIDES := 26
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in RINGS:
		for side: int in SIDES:
			var corners: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var down := float(ring + step.y) / RINGS
				var angle := TAU * (side + step.x) / SIDES
				var wide := lerpf(0.05, 0.165, smoothstep(0.0, 0.22, down)) + 0.02 * down
				var fold := 1.0 + 0.11 * down * sin(angle * 6.0 + down * 2.0)
				corners.append(Vector3(sin(angle) * wide * fold, -down * LONG + 0.02, cos(angle) * wide * 0.42 * fold + 0.01))
			for i: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[i])
	tool.index()
	tool.generate_normals()
	made.add(tool.commit(), Vector3.ZERO, color)
	for side: float in [-1.0, 1.0]:
		made.tube([Vector3(side * 0.12, -0.11, 0.03), Vector3(side * 0.175, -0.3, 0.05), Vector3(side * 0.18, -0.62, 0.06)], 0.038, color, 10)
		made.rounded(Vector3(0.05, 0.16, 0.008), 0.003, Vector3(side * 0.03, -0.12, 0.076), color, Vector3(-14, side * 14, side * 13))
		made.rounded(Vector3(0.09, 0.1, 0.006), 0.003, Vector3(side * 0.085, -0.56, 0.082), color, Vector3(0, side * 24, 0))
	for i: int in 3:
		made.ball(Vector3.ONE * 0.017, Vector3(0.006, -0.27 - i * 0.14, 0.087 + i * 0.004), "#1d1a18 r0.4", Vector3.ZERO, 8)
	return made.build()
