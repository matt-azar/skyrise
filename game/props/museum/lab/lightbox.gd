extends Prop
## An X-ray lightbox with two panes. Each pane steps through the films.

const FOLDER := "res://art/textures/museum_films/"
const FILMS: Array[String] = ["", "jaw", "ammonite", "tooth", "crate"]
const WORDS: Array[String] = ["", "Allosaurus upper jaw. New teeth were waiting behind the old ones.",
	"An ammonite. The animal lived only in the last, open chamber.", "A shark tooth and a mastodon molar. One was for slicing, one for grinding.",
	"Crate 9. Somebody packed a crocodile very carefully."]

var on := true
var showing: Array[int] = [1, 4]

var _panes: Array[StandardMaterial3D] = []
var _light: OmniLight3D
var _switch: Interactable


func _ready() -> void:
	remember()
	for i: int in 2:
		var pane := QuadMesh.new()
		pane.size = Vector2(0.46, 0.575)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pane.material = glow
		_panes.append(glow)
		var x := -0.26 + 0.52 * i
		part(pane, Vector3(x, 1.5, 0.075))
		handle("Next film", Vector3(0.46, 0.575, 0.05), Vector3(x, 1.5, 0.07), func(_player: Player) -> void: _next(i))
	_light = lamp(Vector3(0, 1.5, 0.35), Color("dcecff"), 0.7, 2.6)
	_switch = handle("", Vector3(0.12, 0.08, 0.06), Vector3(0.44, 1.14, 0.09), func(_player: Player) -> void:
		on = not on
		sound("click", Vector3(0.44, 1.14, 0.09), -10.0)
		_show())
	_show()


func capture() -> Dictionary:
	return {"on": on, "films": showing}


func restore(state: Dictionary) -> void:
	on = state.get("on", true)
	var films: Array = state.get("films", showing)
	for i: int in mini(films.size(), 2):
		showing[i] = clampi(int(films[i]), 0, FILMS.size() - 1)
	_show()


func _next(pane: int) -> void:
	showing[pane] = (showing[pane] + 1) % FILMS.size()
	if showing[pane] != 0 and showing[pane] == showing[1 - pane]: # There is one of each.
		showing[pane] = (showing[pane] + 1) % FILMS.size()
	sound("page", Vector3(0, 1.5, 0.1), -8.0, 0.8)
	_show()
	if on and showing[pane] > 0:
		Captions.say(self, WORDS[showing[pane]])


func _show() -> void:
	for i: int in 2:
		var film := FILMS[showing[i]]
		_panes[i].albedo_texture = null if film.is_empty() else load(FOLDER + film + ".jpg") as Texture2D
		_panes[i].albedo_color = (Color(1.0, 1.0, 1.0) if not film.is_empty() else Color(0.86, 0.94, 1.0)) if on else Color(0.07, 0.08, 0.09)
	_light.visible = on
	_light.light_energy = 0.4 + 0.5 * showing.count(0)
	_switch.prompt = "Switch off the lightbox" if on else "Switch on the lightbox"
