class_name CathedralTranseptPicture
extends Prop
## A framed picture. Its middle is the origin, and the wall or altar behind it is at z = 0.
## Stepping up to it gives its title, and lets the player look over it.

## Outlines of a frame, from the picture's edge outward: how far out, and how far off the wall.
const GILDED: Array[Vector2] = [Vector2(-0.006, 0.02), Vector2(-0.006, 0.03), Vector2(0.006, 0.038), Vector2(0.014, 0.034), Vector2(0.034, 0.05), Vector2(0.048, 0.062), Vector2(0.062, 0.056), Vector2(0.066, 0.036), Vector2(0.076, 0.03), Vector2(0.076, 0.0)]
const PLAIN: Array[Vector2] = [Vector2(-0.005, 0.02), Vector2(-0.005, 0.028), Vector2(0.008, 0.033), Vector2(0.014, 0.03), Vector2(0.036, 0.034), Vector2(0.044, 0.04), Vector2(0.05, 0.036), Vector2(0.05, 0.0)]

@export var picture := "calling" ## A file in art/pictures/cathedral_transept.
@export var width := 0.6
@export var height := 0.6
@export var caption := "" ## Its title and painter, said when somebody steps up to it.
@export var gilded := true
@export var glow := 0.1 ## Keeps it from being lost in the dusk.

var _look: PropStation
var _eye := Vector3.ZERO
var _far := 1.0


func _ready() -> void:
	var size := Vector2(width, height)
	part(CathedralTransept.sheet(size, CathedralTransept.picture(picture, glow, 0.6)), Vector3(0, 0, 0.022))
	part(frame(size, GILDED if gilded else PLAIN, Blocks.material(CathedralTransept.GILT if gilded else CathedralTransept.OAK)), Vector3.ZERO)
	_far = clampf(maxf(height * 0.86, width * 0.52), 0.5, 1.5)
	_look = station("Look at the picture", "[W] [A] [S] [D], or move the mouse  Look      [Space]  Closer      [Esc]  Step away",
			Vector3(width, height, 0.05), Vector3(0, 0, 0.03), Vector3(0, 0, _far), Vector3.ZERO)
	_look.field_of_view = 68.0
	_look.began.connect(func() -> void:
		_eye = Vector3(0, 0, _far)
		if not caption.is_empty():
			Captions.say(self, caption, 6.0))
	_look.pressed.connect(_on_pressed)


## A mitered frame around a picture of `size`.
static func frame(size: Vector2, profile: Array[Vector2], material: Material) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in 4:
		var turn := Basis(Vector3.BACK, PI / 2.0 * side)
		var half := size / 2.0 if side % 2 == 0 else Vector2(size.y, size.x) / 2.0
		for i: int in profile.size() - 1:
			var a := profile[i]
			var b := profile[i + 1]
			var normal := turn * Vector3(0, a.y - b.y, b.x - a.x).normalized() # Up from the top edge, then out
			var at: Array[Vector3] = [Vector3(-half.x - a.x, half.y + a.x, a.y), Vector3(-half.x - b.x, half.y + b.x, b.y), Vector3(half.x + b.x, half.y + b.x, b.y), Vector3(half.x + a.x, half.y + a.x, a.y)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				made.set_normal(normal)
				made.set_uv(Vector2(at[k].x, at[k].y + at[k].z))
				made.add_vertex(turn * at[k])
	var back := size / 2.0 + Vector2.ONE * profile[-1].x
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1)]: # Seen through a window behind an altar
		made.set_normal(Vector3.FORWARD)
		made.set_uv(k)
		made.add_vertex(Vector3(back.x * k.x, back.y * k.y, 0))
	made.set_material(material)
	return made.commit()


func _on_pressed(event: InputEvent) -> void:
	var move := Vector2.ZERO
	if event is InputEventMouseMotion:
		move = (event as InputEventMouseMotion).screen_relative * Vector2(0.0008, -0.0008)
	elif event.is_action_pressed(&"fire"):
		_eye.z = _far if _eye.z < _far * 0.8 else _far * 0.45
	else:
		move = Vector2(event.get_action_strength(&"right", true) - event.get_action_strength(&"left", true), event.get_action_strength(&"forward", true) - event.get_action_strength(&"back", true)) * 0.06
	_eye = Vector3(clampf(_eye.x + move.x, -width * 0.45, width * 0.45), clampf(_eye.y + move.y, -height * 0.45, height * 0.45), _eye.z)
	_look.aim(global_transform * Transform3D(Basis.IDENTITY, _eye))
