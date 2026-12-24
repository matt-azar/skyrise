class_name LabLifeWash
extends LabLife
## Soap and paper towels over the sink. The tap is a prop of its own.

const SOAP := Vector3(-0.42, 1.28, 0.06)
const TOWELS := Vector3(0.42, 1.3, 0.08)

var _button: Node3D
var _tongue: Node3D


func _ready() -> void:
	rounded(Vector3(0.1, 0.17, 0.09), 0.012, SOAP + Vector3(0, 0.05, 0), "#e4dfcd r0.4")
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.036, 0.03), Vector2(0.036, 0.05)], SOAP + Vector3(0, -0.08, 0.01), "#d9c88a r0.1")
	_button = pivot(SOAP + Vector3(0, 0.02, 0.05))
	cylinder(0.02, 0.016, Vector3.ZERO, "#b9bcbd r0.3 m0.9", _button).rotation.x = PI / 2.0
	words("SOAP", 0.022, SOAP + Vector3(0, 0.1, 0.0462), INK, "sign")
	handle("Push the soap button", Vector3(0.14, 0.28, 0.14), SOAP + Vector3(0, 0.02, 0.02), func(_player: Player) -> void:
		var tween := create_tween()
		tween.tween_property(_button, ^"position:z", _button.position.z - 0.008, 0.06)
		tween.tween_property(_button, ^"position:z", SOAP.z + 0.05, 0.2)
		noise("lab_life_soap", SOAP, -10.0)
		say("Smells of lemons, and very slightly of thunder."))
	rounded(Vector3(0.28, 0.34, 0.13), 0.014, TOWELS + Vector3(0, 0.06, 0), "#e4dfcd r0.4")
	box(Vector3(0.2, 0.012, 0.005), TOWELS + Vector3(0, -0.085, 0.064), "#26282a r0.6")
	words("TOWELS\nOne is enough", 0.022, TOWELS + Vector3(0, 0.12, 0.0662), INK, "sign")
	_tongue = pivot(TOWELS + Vector3(0, -0.11, 0.045))
	box(Vector3(0.17, 0.1, 0.0015), Vector3(0, -0.03, 0), "#cdb78c r0.95", _tongue)
	handle("Pull a paper towel", Vector3(0.3, 0.4, 0.2), TOWELS, func(player: Player) -> void:
		noise("lab_life_towel", TOWELS, -6.0, randf_range(0.94, 1.06))
		var held := Held.new(&"paper_towel", "Paper towel", Vector3(0.18, 0.02, 0.2))
		held.verb = "Dry your hands"
		held.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.2, 0.1)), Vector3(0.14, -0.2, -0.42))
		var sheet := MeshInstance3D.new()
		sheet.mesh = Blocks.box_mesh(Vector3(0.17, 0.0015, 0.2), "#cdb78c r0.95")
		held.add_child(sheet)
		held.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, "paper_crumple", Vector3.ZERO, -14.0)
			Captions.say(by, "Dry. It was good of them to ask.")
			sheet.mesh = Shapes.sphere(Vector3(0.05, 0.045, 0.05), Blocks.material("#cdb78c r0.95"), 7)
			held.title = "Used towel"
			held.verb = ""
			held.on_use = Callable()
			Hands.of(by).describe()
		Hands.of(player).take(held)
		_tongue.scale.y = 0.2
		create_tween().tween_property(_tongue, ^"scale:y", 1.0, 0.5))
