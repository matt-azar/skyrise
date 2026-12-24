extends Prop
## An oil can on a bracket. Any bracket takes one back.

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	var shelf := BowlingAssembly.new()
	shelf.box(Vector3(0.3, 0.02, 0.17), Vector3(0, 0, 0.085), PlantKit.GREEN)
	shelf.box(Vector3(0.3, 0.12, 0.015), Vector3(0, -0.05, 0.008), PlantKit.GREEN)
	shelf.text("OIL", 0.08, Vector3(0, -0.055, 0.017), PlantKit.CREAM, "deco")
	part(shelf.build(), Vector3.ZERO)
	_shown = pivot(Vector3(0, 0.012, 0.09))
	_can(_shown)
	_handle = handle("Take the oil can", Vector3(0.3, 0.34, 0.2), Vector3(0, 0.1, 0.1), _on_used)


static func held() -> Held:
	var item := Held.new(PlantSqueak.CAN, "Oil can", Vector3(0.12, 0.2, 0.12))
	item.verb = "Squeeze"
	item.pose = Transform3D(Basis(Vector3.UP, 2.4), Vector3(0.24, -0.32, -0.5))
	_can(item)
	item.on_use = func(player: Player) -> void: Sounds.play(player, "plant_oil", Vector3.UP, -10.0)
	return item


static func _can(parent: Node3D) -> void:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.06, 0.01), Vector2(0.045, 0.06), Vector2(0.018, 0.09), Vector2(0.012, 0.11), Vector2(0, 0.112)], Vector3.ZERO, "#a4632f r0.3 m0.8")
	made.tube([Vector3(0, 0.1, 0), Vector3(0.02, 0.17, 0), Vector3(0.1, 0.24, 0)], 0.005, PlantKit.STEEL, 6)
	made.tube([Vector3(-0.045, 0.05, 0), Vector3(-0.085, 0.08, 0), Vector3(-0.06, 0.13, 0), Vector3(-0.01, 0.11, 0)], 0.006, PlantKit.STEEL, 6)
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	parent.add_child(node)


func _on_used(player: Player) -> void:
	if Hands.has(self, PlantSqueak.CAN):
		Hands.of(player).discard()
		_show(true)
	elif _shown.visible:
		Hands.of(player).take(held())
		_show(false)
	sound("plant_gauge_tap", Vector3.ZERO, -8.0, 0.7)


func _show(here: bool) -> void:
	_shown.visible = here
	_handle.prompt = "Take the oil can" if here else "Put back the oil can"


func _physics_process(_delta: float) -> void:
	if not _shown.visible and Engine.get_physics_frames() % 60 == 0 and not Hands.has(self, PlantSqueak.CAN):
		_show(true)
