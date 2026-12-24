class_name AirportCard
extends Held
## A printed card to carry. F brings it up to the eyes and lowers it again.

const LOW := Vector3(0.17, -0.2, -0.42)
const HIGH := Vector3(0.0, -0.01, -0.27)

var raised := false
var face: Node3D


## `lines` are [words, font, height, place on the card, color].
func _init(new_id: StringName, new_title: String, shape: Vector2, paper: String, lines: Array) -> void:
	super(new_id, new_title, Vector3(shape.x, 0.004, shape.y))
	pose = Transform3D(Basis.from_euler(Vector3(1.25, 0, 0)), LOW)
	verb = "Look closer"
	on_use = _toggle
	mass = 0.05
	Blocks.add_mesh(self, "Card", Blocks.box_mesh(Vector3(shape.x, 0.001, shape.y), paper + " r0.8"), Vector3(0, 0.001, 0))
	face = Node3D.new()
	face.position.y = 0.0018
	face.rotation.x = -PI / 2.0
	add_child(face)
	for line: Array in lines:
		write(line[0], line[1], line[2], line[3], Color(String(line[4])))


func write(text: String, font: String, height: float, at: Vector2, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = color
	label.position = Vector3(at.x, at.y, 0)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	face.add_child(label)
	return label


func _enter_tree() -> void:
	raised = false
	pose = Transform3D(Basis.from_euler(Vector3(1.25, 0, 0)), LOW)
	verb = "Look closer"


func _toggle(player: Player) -> void:
	raised = not raised
	pose = Transform3D(Basis.from_euler(Vector3(1.5 if raised else 1.25, 0, 0)), HIGH if raised else LOW)
	basis = pose.basis
	verb = "Lower it" if raised else "Look closer"
	Hands.of(player).describe()
