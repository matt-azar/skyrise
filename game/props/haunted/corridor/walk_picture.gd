class_name HauntedWalkPicture
extends Prop
## A framed picture in the corridor. It hangs crooked again after a
## while, and the long walk puts other pictures in its frame.

const SIZE := Vector2(0.5, 0.64)
const PORTRAITS := "res://art/pictures/haunted/corridor_%s.jpg"
const WALKS := "res://art/textures/haunted_corridor/%s.jpg"
## What the plate under each says.
const REMARKS: Dictionary[String, String] = {
	"waugh": "Great-aunt Hester Merrow, 1791 to 1870.",
	"stefanina": "Mrs. Pell, lodger, 1884 to 1889.",
	"beard": "Uncle Silas Merrow. Last seen in 1891.",
	"draftsman": "Mr. Lowe, who drew the plans for this floor.",
	"count": "Alderman Voss, a customer. Oak, with silver handles.",
	"sheet": "Cousin Edwin Merrow, in his traveling coat.",
	"window": "Mr. Abel Crouch, lodger, room 4.",
	"thinking": "There is no name on the plate.",
	"mandolin": "Miss Orr, lodger, room 3.",
}

@export var work := "waugh"

var shown := ""

var _canvas: MeshInstance3D
var _paint: StandardMaterial3D
var _handle: Interactable
var _tilt := 0.0
var _home := 0.0


func _ready() -> void:
	_home = rotation.z
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	_canvas = part(sheet, Vector3(0, 0, 0.018))
	_paint = StandardMaterial3D.new()
	_paint.roughness = 0.5
	_canvas.material_override = _paint
	_handle = handle("", Vector3(0.6, 0.76, 0.06), Vector3(0, 0, 0.03), _on_used)
	show_work(work)
	lean(0.045 if hash(String(name)) % 3 == 0 else 0.0)
	HauntedHouse.behind_back(self, randf_range(200.0, 400.0), Vector3.ZERO, func() -> void: lean([-0.05, 0.035, 0.06, 0.0].pick_random()))


## Puts another picture in the frame.
func show_work(id: String) -> void:
	if shown == id:
		return
	shown = id
	_paint.albedo_texture = load((WALKS if id.begins_with("walk_") else PORTRAITS) % id) as Texture2D


## Hangs it at an angle, in radians.
func lean(angle: float) -> void:
	_tilt = angle
	rotation.z = _home + angle
	_handle.prompt = "Look closer" if is_zero_approx(angle) else "Straighten the picture"


func remark() -> String:
	if shown.begins_with("walk_"):
		var step := shown.trim_prefix("walk_").to_int()
		return "It is a painting of this corridor." if step == 0 else "It is a painting of this corridor, with somebody at the far end."
	return REMARKS.get(shown, "")


func _on_used(_player: Player) -> void:
	if not is_zero_approx(_tilt):
		sound("creak", Vector3.ZERO, -22.0, 1.7)
		create_tween().tween_method(lean, _tilt, 0.0, 0.4).set_trans(Tween.TRANS_SINE)
		return
	Captions.say(self, remark())
