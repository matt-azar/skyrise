class_name LabTalksSealed
extends Prop
## The answers Dr. Halasz expected, worked out from the practice interviews.

var opened := false

var _flap: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	part(LabTalksKit.join([[LabTalksKit.box(Vector3(0.22, 0.004, 0.133), "#d9c79a r0.9"), Vector3(0, 0.002, 0)], [LabTalksKit.printed("sealed", 0.128), LabTalksKit.at(0, 0.0046, 0, Vector3(-PI / 2.0, 0, 0))]]), Vector3.ZERO)
	_flap = pivot(Vector3(0, 0.005, -0.066))
	part(LabTalksKit.join([[Shapes.prism(PackedVector2Array([Vector2(-0.11, 0), Vector2(0.11, 0), Vector2(0, -0.055)]), 0.0008, Blocks.material("#cdb988 r0.9")), LabTalksKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0))],
		[LabTalksKit.lathe([[0, 0], [0.012, 0], [0.011, 0.003], [0, 0.004]], "#7a2a22 r0.4", 12), Vector3(0, 0.0005, 0.046)]]), Vector3.ZERO, _flap)
	_handle = handle("Open the envelope", Vector3(0.24, 0.07, 0.16), Vector3(0, 0.03, 0), _open)
	_show()


func capture() -> Variant:
	return opened


func restore(state: Variant) -> void:
	opened = bool(state)
	_show()


func _show() -> void:
	_flap.rotation.x = -2.7 if opened else 0.0
	_handle.prompt = "Read the expected answers" if opened else "Open the envelope"


func _open(player: Player) -> void:
	if not opened:
		opened = true
		sound("lab_talks_wrapper", Vector3.ZERO, -10.0, 0.8)
		create_tween().tween_property(_flap, "rotation:x", -2.7, 0.35)
	_show()
	Hands.of(player).take(OfficePaper.make(sheet()))


static func sheet() -> Dictionary:
	return {"name": "expected answers", "style": "typed", "size": [0.21, 0.27], "pages": [[
		{"title": "EXPECTED ANSWERS", "points": 46}, {"small": "Interview 1. From twelve practice interviews.\nI. Halasz, November 13, 1962."}, {"line": true},
		{"text": "Comfortable: yes, 9 of 12.\nAlone: yes, 12 of 12.\nArrived by elevator: 11 of 12.\nObject recognized: the apple, 7 of 12.\nPressed the button: 8 of 12.\nKept silent for ten seconds: 5 of 12.\nExpects to come back: yes, 12 of 12.", "points": 34}, {"gap": 10},
		{"text": "Average time to answer: 2.1 seconds.", "points": 34}]]}
