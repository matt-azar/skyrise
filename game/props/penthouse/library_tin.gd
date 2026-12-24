extends Prop
## A biscuit tin on a high shelf, with a page in it.

const HIGH := 2.3

@export var text := "penthouse_library/missing"

var _lid: Node3D
var _page: Document
var _handle: Interactable
var _is_open := false


func _ready() -> void:
	remember()
	rounded(Vector3(0.25, 0.09, 0.2), 0.02, Vector3(0, 0.045, 0), "#23443a r0.35 m0.4")
	_lid = pivot(Vector3(0, 0.09, -0.1))
	rounded(Vector3(0.256, 0.022, 0.206), 0.01, Vector3(0, 0.011, 0.1), "pent_brass", _lid)
	words("BISCUITS", 0.026, Vector3(0, 0.045, 0.1015), Color("d9b468"), "deco")
	_page = Document.new()
	_page.name = "Page"
	_page.text = text
	_page.position = Vector3(0, 0.096, 0)
	_page.rotation.z = 0.05
	_handle = handle("Open the tin", Vector3(0.27, 0.13, 0.24), Vector3(0, 0.065, 0.01), _on_used)
	_handle.set_meta(&"opens", _page)


func capture() -> Variant:
	return _is_open


func restore(state: Variant) -> void:
	_is_open = bool(state)
	_lid.rotation.x = -1.9 if _is_open else 0.0
	_show_page()
	_handle.prompt = "Read the cut-out page" if _is_open else "Open the tin"


func _on_used(player: Player) -> void:
	if player.camera.global_position.y - global_position.y < -0.75:
		Captions.say(self, "It is too high to reach from the floor. There is a ladder.")
		return
	if not _is_open:
		_is_open = true
		_handle.prompt = "Read the cut-out page"
		_show_page()
		sound("click", Vector3.ZERO, -8.0, 0.7)
		create_tween().tween_property(_lid, "rotation:x", -1.9, 0.4).set_trans(Tween.TRANS_BACK)
	_page.enabled = true
	_page.use(player)


## The page only joins the room once the lid is off. The tin's own handle opens it.
func _show_page() -> void:
	if _is_open and not _page.is_inside_tree():
		add_child(_page)
		_page.enabled = false
		_page.collision_layer = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_page) and _page.get_parent() == null:
		_page.free()
