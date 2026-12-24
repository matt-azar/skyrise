class_name SubwayGlove
extends Prop
## A lost left glove. Five are about the station, and the rack in the parcel office
## has a peg for each.

const COLORS: Array[String] = ["#5a2a1c r0.8", "#23262c r0.85", "#8a7a5c r0.9", "#3c4a34 r0.9", "#d8cfbc r0.9"]
const WORDS: Array[String] = ["Brown kid, a lady's. There is a ticket stub in the thumb.", "Black wool, darned twice by somebody patient.", "Chamois, a driver's. The palm is worn to the shape of a lever.", "Green knitted, a child's. It has a string and nothing on the other end.", "White cotton, a motorman's. Quite clean. Still warm."]

@export_range(0, 4) var which := 0

var _handle: Interactable
var _shown: Node3D


func _ready() -> void:
	add_to_group(&"subway_gloves")
	_shown = pivot(Vector3.ZERO)
	build(which, _shown)
	_handle = handle("Pick up the glove", Vector3(0.24, 0.14, 0.26), Vector3(0, 0.05, 0), func(player: Player) -> void:
		show_it(false)
		sound("subway_paper", Vector3.ZERO, -16.0)
		Hands.of(player).take(held(which)))


func show_it(here: bool) -> void:
	_shown.visible = here
	_handle.enabled = here


static func held(number: int) -> Held:
	var item := Held.new(StringName("subway_glove:%d" % number), "Left glove", Vector3(0.12, 0.03, 0.2))
	item.verb = "Look closer"
	item.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.3, 0)), Vector3(0.18, -0.22, -0.42))
	build(number, item)
	item.on_use = func(player: Player) -> void: Captions.say(player, WORDS[number])
	return item


static func build(number: int, parent: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var small := 0.72 if number == 3 else 1.0
	var add := func(size: Vector3, at: Vector3, turn: float) -> void:
		tool.append_from(Blocks.rounded_mesh(size, 0.01, COLORS[number]), 0, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * small), at * small))
	add.call(Vector3(0.085, 0.024, 0.09), Vector3(0, 0.012, 0), 0.0)
	add.call(Vector3(0.075, 0.026, 0.06), Vector3(0, 0.013, 0.068), 0.0)
	for i: int in 4:
		add.call(Vector3(0.019, 0.02, [0.06, 0.07, 0.075, 0.066][i]), Vector3(-0.031 + 0.021 * i, 0.011, -0.07 - [0.0, 0.006, 0.008, 0.003][i]), 0.1 - 0.07 * i)
	add.call(Vector3(0.02, 0.02, 0.065), Vector3(0.055, 0.011, -0.012), -0.7)
	tool.set_material(Blocks.material(COLORS[number]))
	var made := MeshInstance3D.new()
	made.mesh = tool.commit()
	made.visibility_range_end = 16.0
	parent.add_child(made)
