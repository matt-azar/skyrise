class_name SuburbMailbox
extends Prop
## A mailbox on a post, with a door, a flag and one letter. All the letters are
## for the same person.

@export var address := "6"
@export var letter := "suburb/letter_6"

var is_open := false
var flag_up := true

var _door: Node3D
var _flag: Node3D
var _handle: Interactable
var _page: Document


func _ready() -> void:
	remember()
	_door = pivot(Vector3(0, 0.94, 0.235))
	part(SuburbKit.mesh("street/mailbox", "door"), Vector3.ZERO, _door).name = "Face"
	_handle = handle("", Vector3(0.2, 0.24, 0.08), Vector3(0, 0.1, 0.02), func(_player: Player) -> void: _swing(not is_open), _door)
	_flag = pivot(Vector3(0.102, 1.06, 0.06))
	part(SuburbKit.mesh("street/mailbox", "flag"), Vector3.ZERO, _flag)
	handle("Flag", Vector3(0.05, 0.22, 0.14), Vector3(0.02, 0.09, 0.02), func(_player: Player) -> void: _raise(not flag_up), _flag)
	for side: float in [-1.0, 1.0]:
		var digit := words(address, 0.1, Vector3(side * 0.103, 1.08, -0.05), Color("#2b2d33"), "serif_bold")
		digit.rotation.y = side * PI / 2.0
	_page = Document.new()
	_page.name = "Letter"
	_page.text = letter
	_page.position = Vector3(0, 0.96, 0.02)
	_page.rotation = Vector3(0.05, PI, 0)
	add_child(_page)
	_swing(false, true)
	_raise(true, true)


func capture() -> Variant:
	return [is_open, flag_up]


func restore(state: Variant) -> void:
	_swing(bool(state[0]), true)
	_raise(bool(state[1]), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_page.enabled = now
	_page.visible = now
	_handle.prompt = "Close the mailbox" if now else "Open the mailbox"
	var turn := deg_to_rad(105.0) if now else 0.0
	if instant:
		_door.rotation.x = turn
		return
	sound("mailbox_open" if now else "mailbox_shut", Vector3(0, 1, 0.2), -10.0)
	create_tween().tween_property(_door, ^"rotation:x", turn, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _raise(now: bool, instant := false) -> void:
	flag_up = now
	var turn := 0.0 if now else deg_to_rad(88.0)
	if instant:
		_flag.rotation.x = turn
		return
	sound("suburb_flag", Vector3(0.1, 1.1, 0), -14.0)
	create_tween().tween_property(_flag, ^"rotation:x", turn, 0.2)
