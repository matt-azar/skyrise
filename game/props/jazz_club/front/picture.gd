class_name LullFrontPicture
extends Prop
## A framed picture from art/textures/jazz_front. The origin is its middle, on the wall, and it
## faces +Z. While the club hides, `hidden_picture` takes its place.

@export var texture := "photo_street"
@export var width := 0.6
@export var height := 0.8
@export var frame := "jazz_wood_loose"
@export var mat := 0.05 # The paper border inside the frame.
@export var caption := ""
@export var hidden_picture := ""
@export var hidden_caption := ""

var _sheet: MeshInstance3D
var _hiding := false


func _ready() -> void:
	var still := pivot(Vector3.ZERO)
	var outer := Vector2(width, height) + Vector2.ONE * mat * 2.0
	box(Vector3(outer.x, outer.y, 0.01), Vector3(0, 0, 0.012), "#e4dcc6 r0.95" if mat > 0.0 else LullFront.BLACK, still)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.035, outer.y + 0.07, 0.034), 0.008, Vector3(side * (outer.x / 2.0 + 0.0175), 0, 0.017), frame, still)
		rounded(Vector3(outer.x + 0.07, 0.035, 0.034), 0.008, Vector3(0, side * (outer.y / 2.0 + 0.0175), 0.017), frame, still)
	LullFront.merge(still)
	_sheet = part(LullFront.sheet(texture, Vector2(width, height)), Vector3(0, 0, 0.0185))
	if not hidden_picture.is_empty():
		LullFront.on_raid(self, func(hiding: bool) -> void:
			_hiding = hiding
			_sheet.mesh = LullFront.sheet(hidden_picture if hiding else texture, Vector2(width, height)))
	if not caption.is_empty():
		handle("Look at the picture", Vector3(outer.x, outer.y, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void:
			Captions.say(self, hidden_caption if _hiding else caption, 6.0))
