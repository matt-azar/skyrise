extends Prop
## Ivy's diary. It locks. The key is where she keeps the light.

var is_open := false

var _pages: Document
var _handle: Interactable


func _ready() -> void:
	remember()
	_pages = Document.new()
	_pages.text = "haunted_corridor/diary"
	_pages.position = Vector3(0, 0.031, 0)
	add_child(_pages)
	_handle = handle("Open the diary", Vector3(0.17, 0.08, 0.22), Vector3(0, 0.03, 0), _on_used)
	_show()


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_show()


func _on_used(player: Player) -> void:
	if not Hands.has(self, "diary_key"):
		sound("hotel_locked", Vector3.ZERO, -12.0, 1.4)
		Captions.say(self, "Locked. Along the strap, in tiny letters: \"The key is where I keep the light.\"")
		return
	Hands.of(player).discard()
	sound("hotel_unlock", Vector3.ZERO, -8.0, 1.4)
	is_open = true
	_show()
	_pages.use(player)


func _show() -> void:
	_handle.enabled = not is_open
	_handle.collision_layer = 0 if is_open else Interactable.LAYER
	_pages.visible = is_open
	_pages.enabled = is_open
	_pages.collision_layer = Interactable.LAYER if is_open else 0
