class_name CathedralGlassEasel
extends Prop
## Ines's own window, waxed piece by piece on plate glass so she can judge the colors
## against the sky. The last pieces are in the tray, for whoever comes by.

const PIECES := 8
const PANE := Vector2(0.86, 2.06)
const AT := Vector3(0, 1.78, 0.03)
const SAID: Array[String] = ["A drop of beeswax, and it holds.", "The puffin has its back.", "", "It leans a little. So do they.", "", "Nearly a bird.", "", "All the birds are home."]

var on := 0

var _paint: ShaderMaterial
var _wax: Interactable


func _ready() -> void:
	remember()
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/cathedral/glass_easel.gdshader")
	_paint.set_shader_parameter(&"painting", load(CathedralGlassThings.SHOP + "easel.jpg"))
	_paint.set_shader_parameter(&"kept", load(CathedralGlassThings.SHOP + "easel_kept.png"))
	_paint.set_shader_parameter(&"on", 0.0)
	var pane := part(CathedralGlassThings.quad(PANE, _paint), AT)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_wax = handle("", Vector3(PANE.x, 1.5, 0.1), Vector3(0, 1.55, 0.06), func(_player: Player) -> void: _next())
	_wax.name = "Wax"
	_show()


func _next() -> void:
	if on >= PIECES: # Take them down again: a glazier's work is mostly this.
		on = 0
		sound("cathedral_glass_slide", AT)
		Captions.say(self, "Back in the tray they go. The sky was better on that side anyway.", 3.5)
	else:
		on += 1
		sound("cathedral_glass_wax", AT, 0.0, 0.9 + on * 0.03)
		if not SAID[on - 1].is_empty():
			Captions.say(self, SAID[on - 1], 3.0)
	_show()


func _show() -> void:
	_paint.set_shader_parameter(&"on", float(on))
	_wax.prompt = "Wax on the next piece" if on < PIECES else "Take the pieces down"


func capture() -> Dictionary:
	return {"on": on}


func restore(state: Dictionary) -> void:
	on = clampi(int(state.get("on", 0)), 0, PIECES)
	_show()
