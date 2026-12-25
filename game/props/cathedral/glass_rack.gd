class_name CathedralGlassRack
extends Prop
## Sheets of hand-blown glass standing in a rack before the windows, to take and look through.

@export var first := 0 ## Which glass is on the left. See CathedralGlassDesign.GLASS.
@export var count := 9
@export var step := 0.4
@export var low := 0.86

const SHEET := Vector2(0.36, 0.5)


func _ready() -> void:
	for i: int in count:
		var glass := first + i
		var at := Vector3((i - (count - 1) / 2.0) * step, low + SHEET.y / 2.0, 0.0)
		var paint := CathedralGlassThings.shining(CathedralGlassThings.SHOP + "sheet.jpg", 1.25, CathedralGlassDesign.color_of(glass), Rect2(i * 0.23, i * 0.31, 1.1, 0.8))
		paint.set_shader_parameter(&"streaks", 0.5)
		var sheet := part(CathedralGlassThings.quad(SHEET, paint), at)
		sheet.rotation.x = -0.06
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.visibility_range_end = 0.0
		var take := handle("Take the %s glass" % CathedralGlassDesign.NAMES[glass].to_lower(), Vector3(SHEET.x, SHEET.y, 0.06), at, _take.bind(sheet, glass))
		take.name = "Sheet%d" % i


## There is always another behind it, except while this one is out for a moment.
func _take(player: Player, sheet: MeshInstance3D, glass: int) -> void:
	var item := Hands.of(player).item
	if item != null and item.id == StringName("glass_sheet:%d" % glass):
		Hands.of(player).discard()
		sound("cathedral_glass_slide", sheet.position, -6.0, 0.9)
		return
	Hands.of(player).take(CathedralGlassThings.held(glass))
	sound("cathedral_glass_slide", sheet.position, -4.0)
	var up := create_tween()
	sheet.position.y -= 0.12
	up.tween_property(sheet, "position:y", low + SHEET.y / 2.0, 0.6).set_trans(Tween.TRANS_SINE)
