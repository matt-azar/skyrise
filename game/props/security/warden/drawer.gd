extends Prop
## One drawer of a desk or cupboard, with something to read inside. The origin
## is the bottom of its front, and it slides toward +Z.

@export var wide := 0.54
@export var tall := 0.17
@export var deep := 0.4
@export var title := "drawer"
@export var text := ""

var is_open := false

var _slide: Node3D
var _handle: Interactable
var _paper: Document


func _ready() -> void:
	remember()
	_slide = pivot(Vector3.ZERO)
	rounded(Vector3(wide, tall - 0.02, 0.02), 0.005, Vector3(0, tall / 2.0, 0.012), "pent_walnut", _slide)
	rounded(Vector3(0.1, 0.014, 0.02), 0.005, Vector3(0, tall / 2.0, 0.032), "hotel_brass", _slide)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, tall * 0.7, deep), Vector3(side * (wide / 2.0 - 0.02), tall * 0.4, -deep / 2.0), "#6a4a30 r0.8", _slide)
	box(Vector3(wide - 0.04, 0.01, deep), Vector3(0, 0.02, -deep / 2.0), "#6a4a30 r0.8", _slide)
	_handle = handle("", Vector3(wide, tall, 0.08), Vector3(0, tall / 2.0, 0.03), func(_player: Player) -> void: _pull(not is_open), _slide)
	if not text.is_empty():
		_paper = Document.new()
		_paper.name = "Paper"
		_paper.text = text
		_paper.position = Vector3(0.02, 0.035, -deep * 0.42)
		_paper.rotation.y = 0.12
		_slide.add_child(_paper)
	_pull(false, true)


func _pull(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = ("Close the " if now else "Open the ") + title
	if _paper != null:
		_paper.enabled = now
		_paper.collision_layer = Interactable.LAYER if now else 0
	var to := deep * 0.85 if now else 0.0
	if instant:
		_slide.position.z = to
		return
	sound("office80_drawer_open" if now else "office80_drawer_close", Vector3.ZERO, -10.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_slide, "position:z", to, 0.35)


func capture() -> bool:
	return is_open


func restore(state: Variant) -> void:
	_pull(bool(state), true)
