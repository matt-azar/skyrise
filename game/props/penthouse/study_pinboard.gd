extends Prop
## A cork board with room for one more page: yours, from the typewriter.

const Page := preload("res://game/props/penthouse/study_page.gd")
const Typewriter := preload("res://game/props/penthouse/study_typewriter.gd")

@export var corner := Vector3(0.42, -0.02, 0.022)

var _page: Page
var _handle: Interactable


func _ready() -> void:
	remember()
	_handle = handle("", Vector3(0.24, 0.32, 0.03), corner + Vector3(0, 0, 0.0), _on_used)
	ball(0.006, corner + Vector3(0.02, 0.13, 0.008), "pent_brass")
	_tell()


func capture() -> Variant:
	return _page.strikes if _page != null else null


func restore(state: Variant) -> void:
	if state != null:
		_pin((state as Array).duplicate(true))


func _pin(strikes: Array) -> void:
	_page = Page.new()
	_page.strikes = strikes
	_page.redraw()
	_page.position = corner + Vector3(0, -0.14, 0.001)
	_page.rotation.z = -0.03
	add_child(_page)
	_tell()


func _tell() -> void:
	_handle.prompt = "Take down your page" if _page != null else "Pin up a page"


func _on_used(player: Player) -> void:
	if _page != null:
		var strikes := _page.strikes
		_page.queue_free()
		_page = null
		sound("page", corner, -10.0)
		Hands.of(player).take(Typewriter.held_page(strikes))
	elif Hands.has(self, "typed_page"):
		_pin(Hands.of(player).item.data["strikes"])
		Hands.of(player).discard()
		sound("click", corner, -10.0, 0.8)
	else:
		Captions.say(self, "There is a spare pin. The typewriter has paper.")
	_tell()
