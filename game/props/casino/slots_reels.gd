class_name CasinoSlotsReels
extends MeshInstance3D
## The reels and counters of slot machines: windows drawn in one go, whatever they show.
## Only a drum that turns costs anything, and only while it turns.

const SHADER := preload("res://game/props/casino/slots_reels.gdshader")
const DIGITS := 3 ## The strip to give `window` for a counter.

var spots := PackedFloat32Array()
var smear := PackedFloat32Array()

var _tool := SurfaceTool.new()
var _paint := ShaderMaterial.new()


## `theme` names an entry in data/casino_slots.json, whose strips these windows show.
func _init(theme: Dictionary, reach := 1.18) -> void:
	spots.resize(64)
	smear.resize(64)
	var cells := PackedInt32Array()
	for strip: Array in theme.strips:
		for symbol: float in strip:
			cells.append(int(theme.row) * 8 + int(symbol))
	for digit: int in 10:
		cells.append(digit / 2 * 8 + 6 + digit % 2)
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"symbols", load(CasinoSlots.ART + "symbols.png"))
	_paint.set_shader_parameter(&"cells", cells)
	_paint.set_shader_parameter(&"reach", reach)
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.set_material(_paint)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED


## Adds a window with its middle at `at`, facing +Z of it.
func window(at: Transform3D, size: Vector2, drum: int, strip: int) -> void:
	CasinoSlots.pane(_tool, at, size, Rect2(0, 0, 1, 1), Color.WHITE, Vector2(drum, strip))


func finish() -> void:
	refresh()
	mesh = _tool.commit()


func refresh() -> void:
	_paint.set_shader_parameter(&"spots", spots)
	_paint.set_shader_parameter(&"smear", smear)
