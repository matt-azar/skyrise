extends Prop
## Jars of shells, books and small boxes. Shells can be held to the ear, and two
## of the books are worth opening.

const SHELLS: Array[Array] = [["Whelk", "e8c8a0"], ["Moon snail", "cfc4b8"], ["Scallop", "e09a80"], ["Cowrie", "b98a5a"]]
const HEARD: Array[String] = ["The sea.", "The sea, and somebody walking.", "The sea. Then a door.", "This room, from outside."]

static var _shapes: Dictionary[int, ArrayMesh] = {}

var _listened := 0


func _ready() -> void:
	_fill_jars()
	_fill_books()
	ShopKit.hide_far(self)
	words("SHELLS AND BOOKS", 0.05, Vector3(0, 1.825, 0.215), Color("d9b46a"), "deco")
	for i: int in 4:
		handle("Take a shell", Vector3(0.24, 0.3, 0.26), Vector3(-0.72 + i * 0.48, 1.15, 0), _take.bind(i))
	PictureDocument.place(self, ShopKit.SHOP + "guide", ShopKit.place(Vector3(-0.45, 1.6, 0.05), Vector3(-0.3, 0, 0)), true)
	PictureDocument.place(self, ShopKit.SHOP + "song", ShopKit.place(Vector3(0.5, 1.59, 0.05), Vector3(-0.3, 0, 0)), true)


## `fine` ones are for holding; the rest lie in heaps.
static func shell(kind: int, fine := false) -> ArrayMesh:
	var key := kind + (10 if fine else 0)
	if _shapes.has(key):
		return _shapes[key]
	var mesh := ShopMesh.rough(1.0 if fine else 0.65)
	var color := Color(String(SHELLS[kind][1]))
	match kind:
		0, 1: # A coil that grows as it winds.
			var path: Array[Vector3] = []
			var girths: Array[Vector2] = []
			var turns := 3.2 if kind == 0 else 2.6
			var steps := 34 if fine else 15
			for i: int in steps:
				var part_way := float(i) / (steps - 1)
				var big := pow(part_way, 1.5) * 0.026 + 0.0012
				var angle := part_way * turns * TAU
				path.append(Vector3(cos(angle) * big * 0.85, (0.075 if kind == 0 else 0.042) * (1.0 - pow(part_way, 1.3)) + 0.018, sin(angle) * big * 0.85))
				girths.append(Vector2.ONE * big * (0.72 if kind == 0 else 0.92))
			mesh.limb(path, girths, color.lightened(0.25), 9 if fine else 6, Vector3.ZERO, color)
			if kind == 0:
				mesh.limb([Vector3(0.012, 0.025, 0.004), Vector3(0.01, 0.0, 0.008), Vector3(0.004, -0.02, 0.012)], [Vector2(0.02, 0.018), Vector2(0.012, 0.011), Vector2(0.003, 0.003)] as Array[Vector2], color, 9)
		2:
			for i: int in 9:
				var turn := lerpf(-1.05, 1.05, i / 8.0)
				var way := Vector3(sin(turn), cos(turn), 0)
				var arch := 0.016 * cos(turn * 0.8)
				mesh.limb([Vector3(0, 0.004, 0.0), way * 0.024 + Vector3(0, 0, arch), way * 0.05 + Vector3(0, 0, arch * 0.6), way * 0.06], [Vector2(0.002, 0.002), Vector2(0.006, 0.004), Vector2(0.0105, 0.005), Vector2(0.008, 0.002)] as Array[Vector2], color.lightened(0.3), 6 if fine else 4, Vector3(cos(turn), -sin(turn), 0), color)
			mesh.block(Vector3(0.03, 0.01, 0.006), Vector3(0, 0.004, 0), color)
		3:
			mesh.ball(Vector3(0.042, 0.032, 0.062), Vector3(0, 0.016, 0), color, Vector3.ZERO, 14 if fine else 10)
			mesh.ball(Vector3(0.012, 0.004, 0.052), Vector3(0, 0.0015, 0), Color("efe2cc"), Vector3.ZERO, 8)
			for i: int in (9 if fine else 0):
				mesh.ball(Vector3(0.008, 0.003, 0.008), Vector3(sin(i * 2.4) * 0.011, 0.0305 - absf(sin(i * 2.4)) * 0.003, -0.018 + i * 0.0045), Color("f0dcb8"), Vector3.ZERO, 6)
	_shapes[key] = mesh.commit(ShopMesh.finish(0.3))
	return _shapes[key]


func _fill_jars() -> void:
	var glass := ShopMesh.new()
	var lids := ShopMesh.new()
	for i: int in 4:
		var x := -0.72 + i * 0.48
		glass.turned([Vector2(0.09, 0), Vector2(0.105, 0.012), Vector2(0.105, 0.19), Vector2(0.085, 0.215), Vector2(0.085, 0.235)], Vector3(x, 1.002, 0), Color.WHITE, 22)
		lids.turned([Vector2(0.088, 0), Vector2(0.092, 0.004), Vector2(0.092, 0.018), Vector2(0.03, 0.028), Vector2(0.012, 0.034), Vector2(0.016, 0.046), Vector2(0, 0.055)], Vector3(x, 1.236, 0), Color("c8924a"), 20)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = shell(i)
		many.instance_count = 13
		for j: int in 13:
			var way := j * 2.4
			var off := 0.064 * sqrt(fmod(j * 0.37, 1.0))
			many.set_instance_transform(j, ShopKit.place(Vector3(x + cos(way) * off, 1.012 + (j / 13.0) * 0.14, sin(way) * off), Vector3(j * 1.3, j * 2.1, j * 0.7), 0.85))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)
	part(glass.commit(Blocks.material("#e6f4ee r0.04 a0.09")), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part(lids.commit(ShopMesh.finish(0.28, 1.0)), Vector3.ZERO)


## Rows of spines on the lower shelves, and stands for the two on show.
func _fill_books() -> void:
	var mesh := ShopMesh.new()
	var cloth: Array[Color] = [Color("1c5a54"), Color("5b2418"), Color("17324a"), Color("b98a3a"), Color("3a4a34"), Color("7a4a5a")]
	var random := RandomNumberGenerator.new()
	random.seed = 9
	for shelf: float in [0.12, 0.56]:
		var x := -0.9
		while x < 0.86:
			var thick := random.randf_range(0.02, 0.05)
			var tall := random.randf_range(0.2, 0.32)
			if random.randf() < 0.07:
				x += 0.09
				continue
			var tint: Color = cloth[random.randi() % cloth.size()]
			mesh.block(Vector3(thick - 0.002, tall, 0.2), Vector3(x + thick / 2.0, shelf + tall / 2.0, 0.03), tint)
			for band: float in [0.14, 0.8]:
				mesh.block(Vector3(thick - 0.001, 0.006, 0.0), Vector3(x + thick / 2.0, shelf + tall * band, 0.1306), Color("d9b46a"))
			x += thick
	for x: float in [-0.45, 0.5]:
		mesh.block(Vector3(0.18, 0.012, 0.08), Vector3(x, 1.476, 0.07), Color("4a2e1c"))
		mesh.block(Vector3(0.17, 0.225, 0.02), Vector3(x, 1.593, 0.037), cloth[0] if x < 0 else cloth[1], Vector3(-0.3, 0, 0))
	for i: int in 3: # Boxed sets of nothing in particular, stacked.
		mesh.block(Vector3(0.2 - i * 0.02, 0.06, 0.16), Vector3(0.02, 1.472 + i * 0.061, 0), [Color("d8cfae"), Color("1c5a54"), Color("b0502c")][i], Vector3(0, i * 0.2 - 0.15, 0))
	part(mesh.commit(ShopMesh.finish(0.75)), Vector3.ZERO)


func _take(player: Player, kind: int) -> void:
	sound("aquarium_token", Vector3(-0.72 + kind * 0.48, 1.2, 0), -16.0, 0.6)
	var held := Held.new(&"shell", SHELLS[kind][0], Vector3(0.06, 0.06, 0.06))
	held.data = {"price": 1}
	var toy := MeshInstance3D.new()
	toy.mesh = shell(kind, true)
	toy.position.y = 0.02 if kind == 0 else 0.0
	held.add_child(toy)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.5, 0)), Vector3(0.11, -0.13, -0.28))
	held.verb = "Listen"
	held.on_use = func(by: Player) -> void:
		if held.has_meta(&"listening"):
			return
		held.set_meta(&"listening", true)
		var rest := held.pose
		var lift := held.create_tween().set_trans(Tween.TRANS_SINE)
		lift.tween_property(held, "pose:origin", Vector3(0.2, -0.02, -0.14), 0.5)
		Sounds.play(by.camera, "aquarium_shell", Vector3(0.15, 0, 0), -6.0)
		lift.tween_interval(3.6)
		lift.tween_callback(func() -> void:
			Captions.say(held, HEARD[_listened % HEARD.size()])
			_listened += 1)
		lift.tween_interval(1.0)
		lift.tween_property(held, "pose:origin", rest.origin, 0.5)
		lift.tween_callback(func() -> void: held.remove_meta(&"listening"))
	Hands.of(player).take(held)
