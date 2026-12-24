class_name KitchenNapkin
extends Held
## A paper napkin. Fold it enough times and it is a crane.

const STEPS: Array[String] = ["Napkin", "Folded napkin", "Paper kite", "Paper crane"]

var _look: MeshInstance3D


func _init() -> void:
	super(&"napkin", STEPS[0], Vector3(0.12, 0.02, 0.12))
	data = {"folds": 0}
	pose = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.5), Vector3(0.1, -0.2, -0.4))
	on_use = func(player: Player) -> void:
		data.folds = int(data.folds) + 1
		Sounds.play(player.camera, "page", Vector3(0, -0.1, -0.3), -10.0, 1.2 + 0.1 * int(data.folds))
		if data.folds == STEPS.size() - 1:
			Captions.say(self, "A crane. Your hands knew how. You did not.")
		_show()
		Hands.of(player).describe()
	_show()


func _show() -> void:
	var folds: int = data.folds
	title = STEPS[folds]
	verb = "Fold" if folds < STEPS.size() - 1 else ""
	if _look != null:
		_look.queue_free()
	_look = Kitchen.model("napkin%d" % folds, _build.bind(folds))
	add_child(_look)


static func _build(root: Node3D, folds: int) -> void:
	const PAPER := "#f4f1e8 r0.95"
	match folds:
		0:
			Kitchen.box(root, Vector3(0.13, 0.002, 0.13), Vector3(0, 0.001, 0), PAPER)
			Kitchen.box(root, Vector3(0.13, 0.0004, 0.01), Vector3(0, 0.0022, 0.05), "#d88a28 r0.9")
		1:
			var half := Kitchen.put(root, Shapes.prism(PackedVector2Array([Vector2(-0.09, 0), Vector2(0.09, 0), Vector2(0, 0.09)]), 0.005, Blocks.material(PAPER)), Vector3(0, 0.003, 0.03))
			half.rotation.x = -PI / 2.0
		2:
			var kite := Kitchen.put(root, Shapes.prism(PackedVector2Array([Vector2(0, -0.075), Vector2(0.03, 0.02), Vector2(0, 0.05), Vector2(-0.03, 0.02)]), 0.008, Blocks.material(PAPER)), Vector3(0, 0.004, 0))
			kite.rotation.x = -PI / 2.0
		_:
			var body := Kitchen.put(root, Shapes.prism(PackedVector2Array([Vector2(-0.02, 0.012), Vector2(0, 0), Vector2(0.02, 0.012), Vector2(0, 0.026)]), 0.012, Blocks.material(PAPER)), Vector3.ZERO)
			body.rotation.y = PI / 2.0
			for side: float in [-1.0, 1.0]:
				var wing := Kitchen.put(root, Shapes.prism(PackedVector2Array([Vector2(-0.018, 0), Vector2(0.018, 0), Vector2(0.004, 0.065)]), 0.0016, Blocks.material(PAPER)), Vector3(side * 0.004, 0.016, 0))
				wing.rotation = Vector3(0, PI / 2.0, 0)
				wing.rotate(Vector3.BACK, -side * 1.05)
			var neck := Kitchen.put(root, Shapes.prism(PackedVector2Array([Vector2(0.008, 0.01), Vector2(0.018, 0.008), Vector2(0.044, 0.058), Vector2(0.056, 0.046), Vector2(0.041, 0.064)]), 0.003, Blocks.material(PAPER)), Vector3.ZERO)
			neck.rotation.y = PI / 2.0
			var tail := Kitchen.put(root, Shapes.prism(PackedVector2Array([Vector2(-0.008, 0.01), Vector2(-0.018, 0.008), Vector2(-0.052, 0.056)]), 0.003, Blocks.material(PAPER)), Vector3.ZERO)
			tail.rotation.y = PI / 2.0
