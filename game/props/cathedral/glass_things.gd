class_name CathedralGlassThings
## Small shared parts for the glazier's rooms: pictures with light behind them, and
## pieces of glass to carry and look through.

const SHOP := "res://art/pictures/cathedral_glass/shop/"
const NEAR := Transform3D(Basis.IDENTITY, Vector3(0, -0.22, -0.27)) ## Held up to the eyes.


## A picture that shines, or a part of one: `cell` is where it starts and how much of it, from 0 to 1.
static func shining(picture: String, glow := 1.0, color := Color.WHITE, cell := Rect2(0, 0, 1, 1)) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/cathedral/glass_sheet.gdshader")
	made.set_shader_parameter(&"sheet", load(picture))
	made.set_shader_parameter(&"color", color)
	made.set_shader_parameter(&"glow", glow)
	made.set_shader_parameter(&"cell", Vector4(cell.position.x, cell.position.y, cell.size.x, cell.size.y))
	return made


static func quad(size: Vector2, material: Material) -> QuadMesh:
	var made := QuadMesh.new()
	made.size = size
	made.material = material
	return made


## A sheet of colored glass to carry. F holds it up to the eyes.
static func held(glass: int) -> Held:
	var title: String = CathedralGlassDesign.NAMES[glass] + " glass"
	var made := Held.new(StringName("glass_sheet:%d" % glass), title, Vector3(0.36, 0.44, 0.03))
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/cathedral/glass_through.gdshader")
	paint.set_shader_parameter(&"sheet", load(SHOP + "sheet.jpg"))
	paint.set_shader_parameter(&"color", CathedralGlassDesign.color_of(glass))
	var pane := MeshInstance3D.new()
	pane.mesh = quad(Vector2(0.36, 0.44), paint)
	pane.position.y = 0.22
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.add_child(pane)
	made.verb = "Look through it"
	made.pose = _low()
	made.on_use = _raise.bind(made, pane)
	return made


static func _raise(player: Player, item: Held, pane: MeshInstance3D) -> void:
	var up := not bool(item.data.get("up", false))
	item.data["up"] = up
	item.pose = NEAR if up else _low()
	pane.scale = Vector3(3.4, 1.6, 1) if up else Vector3.ONE # Close to, it fills the view.
	item.transform = item.pose
	item.verb = "Lower it" if up else "Look through it"
	Hands.of(player).describe()
	Sounds.play(player, "cathedral_glass_slide", Vector3.ZERO, -14.0, 1.2)


static func _low() -> Transform3D:
	return Transform3D(Basis(Vector3(0.12, 0.96, 0.2).normalized(), 0.35), Vector3(0.2, -0.39, -0.5))
