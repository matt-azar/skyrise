class_name HauntedBackdrop
extends HauntedAtticProp
## Painted canvases on rollers behind the sitter's chair. The cord brings down
## the next. The last one was not ordered by anybody.
##
## The origin is on the ground in the middle, and the paintings face +Z.

const SCENES: Array[Array] = [
	["res://art/pictures/hotel/schroon.jpg", "A lake, for the well-to-do."],
	["res://art/pictures/hotel/moonlight.jpg", "Moonlight, for widows."],
	["res://art/pictures/hotel/thunder_storm.jpg", "Weather, for gentlemen who wish to look brave."],
	["res://art/textures/haunted_attic/lift.webp", "Nobody ordered this one. The paint is still wet."],
]
const SIZE := Vector2(2.9, 2.4)

var scene := 0

var _cloth: ShaderMaterial
var _canvas: MeshInstance3D
var _weight: Node3D
var _busy := false
var _cord: Interactable


func _ready() -> void:
	remember()
	_cloth = ShaderMaterial.new()
	_cloth.shader = load("res://game/props/haunted/attic/canvas.gdshader") as Shader
	_canvas = sheet(SIZE, _cloth, Vector3(0, 0.12 + SIZE.y / 2.0, 0.06))
	_weight = pivot(Vector3(0, 0.1, 0.06))
	cylinder(0.022, SIZE.x + 0.06, Vector3.ZERO, "haunted_wood", _weight).rotation.z = PI / 2.0
	for i: int in SCENES.size(): # The rollers, one behind another.
		cylinder(0.045, SIZE.x + 0.1, Vector3(0, 2.6 + 0.04 * (i % 2), 0.05 - i * 0.05), "#a89878 r0.9").rotation.z = PI / 2.0
	tube([Vector3(1.55, 2.62, 0.08), Vector3(1.56, 1.4, 0.1), Vector3(1.55, 1.05, 0.1)], 0.005, "#a08a5e r0.95")
	lathe([Vector2(0, 0), Vector2(0.02, 0.01), Vector2(0.024, 0.03), Vector2(0.008, 0.06), Vector2(0, 0.06)], Vector3(1.55, 0.99, 0.1), "haunted_wood")
	_cord = handle("Roll down the next backdrop", Vector3(0.24, 0.9, 0.26), Vector3(1.55, 1.3, 0.12), func(_by: Player) -> void: show_scene((scene + 1) % SCENES.size()))
	_paint(1.0)


func show_scene(which: int) -> void:
	if _busy:
		return
	_busy = true
	sound("curtain", Vector3(0, 2.4, 0), -10.0, 0.8)
	var roll := create_tween().set_trans(Tween.TRANS_SINE)
	roll.tween_method(_paint, 1.0, 0.02, 0.9)
	roll.tween_callback(func() -> void: scene = which)
	roll.tween_method(_paint, 0.02, 1.0, 1.1)
	roll.tween_callback(func() -> void:
		_busy = false
		sound("thud", Vector3(0, 0.2, 0), -20.0, 1.4)
		Captions.say(self, SCENES[scene][1]))


func _paint(down: float) -> void:
	_cloth.set_shader_parameter(&"picture", load(SCENES[scene][0]))
	_cloth.set_shader_parameter(&"shown", down)
	var top := 0.12 + SIZE.y
	_canvas.scale.y = down
	_canvas.position.y = top - SIZE.y * down / 2.0
	_weight.position.y = top - SIZE.y * down - 0.02


func capture() -> Variant:
	return scene


func restore(state: Variant) -> void:
	scene = int(state) % SCENES.size()
	_paint(1.0)
