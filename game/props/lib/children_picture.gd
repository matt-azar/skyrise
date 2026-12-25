class_name LibChildrenPicture
extends Prop
## A framed picture from an old children's book. `work` names one in
## data/grand_library/children_walls.json. The origin is the middle of its back, and it
## faces +Z.

const DATA := "res://data/grand_library/children_walls.json"
const ART := "res://art/grand_library/children/wall_%s.webp"

@export var work := "book_week"
@export var frame := "#b08c46 r0.45 m0.3"

var _fact: Dictionary = {}


func _ready() -> void:
	_fact = (Building.read_json(DATA) as Dictionary).get(work, {})
	if _fact.is_empty():
		push_error("No picture called " + work)
		return
	var size := Vector2(_fact.wide, float(_fact.wide) / float(_fact.shape))
	var mat := 0.045
	var outer := size + Vector2.ONE * mat * 2.0
	var pieces: Array[Array] = [[Ironwork.box(Vector3(outer.x, outer.y, 0.01), 0.0, "#e6dcc4 r0.95"), Vector3(0, 0, 0.008)]]
	for side: float in [-1.0, 1.0]:
		pieces.append([Ironwork.box(Vector3(0.032, outer.y + 0.06, 0.03), 0.006, frame), Vector3(side * (outer.x / 2 + 0.012), 0, 0.015)])
		pieces.append([Ironwork.box(Vector3(outer.x + 0.06, 0.032, 0.03), 0.006, frame), Vector3(0, side * (outer.y / 2 + 0.012), 0.015)])
	part(Ironwork.join(pieces, "lib_children_frame_" + work + frame), Vector3.ZERO)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(ART % work) as Texture2D
	paint.roughness = 0.55
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paint
	part(quad, Vector3(0, 0, 0.0138)).visibility_range_end = 0.0
	handle("Look at the picture", Vector3(outer.x, outer.y, 0.05), Vector3(0, 0, 0.02), func(_p: Player) -> void: Captions.say(self, "%s. %s." % [_fact.title, _fact.by], 4.5))
