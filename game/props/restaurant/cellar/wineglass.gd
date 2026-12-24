class_name RestCellarWineglass
extends Prop
## A glass on a table. The decanter fills it, and then it can be drunk.

var wine := "" ## The name of what is in it.
var color := Color("5a1016")

var _glass: RestCellarGlass
var _handle: Interactable


func _ready() -> void:
	remember()
	_glass = RestCellarGlass.new("wine")
	add_child(_glass)
	_handle = handle("A clean glass", Vector3(0.1, 0.19, 0.1), Vector3(0, 0.095, 0), _use)


func _use(player: Player) -> void:
	if not wine.is_empty():
		sound("penthouse_sip", Vector3(0, 0.15, 0), -8.0)
		Captions.say(self, "%s. It is still telling you something after it has gone." % wine)
		wine = ""
		_show()
		return
	var carried := Hands.of(player).item
	if carried == null or not String(carried.id).begins_with("decanter:"):
		Captions.say(self, "Clean, and waiting. Something should be decanted.")
	elif RestCellarDecanter.pour(carried):
		wine = String(carried.data.name)
		color = RestCellarDecanter.color(carried)
		sound("hotel_pour", Vector3(0, 0.15, 0), -8.0)
		Hands.of(player).describe()
		_show()
	else:
		Captions.say(self, "The decanter is empty.")


func _show() -> void:
	_glass.fill(0.36 if not wine.is_empty() else 0.0, color)
	_handle.prompt = "Drink the wine" if not wine.is_empty() else "A clean glass"


func capture() -> Dictionary:
	return {"wine": wine, "color": color.to_html(false)}


func restore(state: Dictionary) -> void:
	wine = String(state.get("wine", ""))
	color = Color(String(state.get("color", "5a1016")))
	_show()
