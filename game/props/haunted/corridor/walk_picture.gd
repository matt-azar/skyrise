class_name HauntedWalkPicture
extends Prop
## A framed picture in the corridor. It hangs crooked again as soon as nobody is
## looking, and the long walk puts other pictures in its frame.

const SIZE := Vector2(0.5, 0.64)
const PORTRAITS := "res://art/pictures/haunted/corridor_%s.jpg"
const WALKS := "res://art/textures/haunted_corridor/%s.jpg"
## What the plate under each says, more or less.
const REMARKS: Dictionary[String, String] = {
	"waugh": "Great-aunt Hester. She disapproved of the frame, the light, and you.",
	"stefanina": "Mrs. Pell, lodger. \"The bed is adequate. The walls are attentive.\"",
	"beard": "Uncle Silas. He went to see what was at the end of the corridor.",
	"draftsman": "Mr. Lowe drew the plans for this floor. He drew them again every morning.",
	"count": "Alderman Voss, a satisfied customer. Oak, with silver handles.",
	"sheet": "Cousin Edwin, dressed to leave. The coat is still downstairs.",
	"window": "Mr. Abel Crouch, lodger. He paid for a room with a view, and watched it.",
	"thinking": "Nobody remembers her name. She is trying to, as well.",
	"mandolin": "Miss Orr, lodger, room 3. It was room 3 at the time.",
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
	HauntedHouse.behind_back(self, randf_range(20.0, 40.0), Vector3.ZERO, func() -> void: lean([-0.05, 0.035, 0.06, 0.0].pick_random()))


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
		return "It is this corridor. " + ("There is nobody in it." if step == 0 else "There is somebody in it, a long way off." if step < 4 else "Somebody is standing in it." if step < 7 else "You know that coat.")
	return REMARKS.get(shown, "")


func _on_used(_player: Player) -> void:
	if not is_zero_approx(_tilt):
		sound("creak", Vector3.ZERO, -22.0, 1.7)
		create_tween().tween_method(lean, _tilt, 0.0, 0.4).set_trans(Tween.TRANS_SINE)
		return
	Captions.say(self, remark())
