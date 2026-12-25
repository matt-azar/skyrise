class_name LullFrontRaid
extends Prop
## Shows its still parts only while the club hides, or only while it does not. Put it on a prop
## with boxes. `picture`, if given, hangs at the origin, `size` wide and high.

@export var while_hiding := true
@export var picture := ""
@export var size := Vector3(1.9, 1.19, 0.1)
@export var text := ""
@export var text_height := 0.12
@export var material := "#c77a55 r0.3 m0.9"
@export var note := ""


func _ready() -> void:
	if not picture.is_empty():
		part(LullFront.sheet(picture, Vector2(size.x, size.y)), Vector3(0, 0, 0.012))
	if not text.is_empty():
		var face := FontVariation.new()
		face.base_font = Lettering.font("deco")
		face.spacing_glyph = 4
		var letters := TextMesh.new()
		letters.text = text
		letters.font = face
		letters.font_size = 64
		letters.pixel_size = text_height / 64.0
		letters.depth = 0.015
		letters.curve_step = 2.0
		letters.material = Blocks.material(material)
		part(letters, Vector3(0, 0, 0.012))
	if not note.is_empty():
		handle("Look", size, Vector3.ZERO, func(_player: Player) -> void: Captions.say(self, note, 5.0))
	LullFront.on_raid(self, _show)
	_show(false)


func _show(hiding: bool) -> void:
	visible = hiding == while_hiding
	collision_layer = 1 if visible else 0
	for node: Node in get_children():
		if node is Interactable:
			(node as Interactable).collision_layer = Interactable.LAYER if visible else 0
