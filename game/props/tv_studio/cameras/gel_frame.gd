class_name GelFrame
## A sheet of colored gel in a steel frame, to look through or slide into a lamp.

const IDS: Array[String] = ["amber", "orange", "teal", "night", "rose"]
const TINTS: Dictionary[String, Color] = {
	"amber": Color("#ffd070"), "orange": Color("#ff9450"), "teal": Color("#6ed0cc"), "night": Color("#7c96f0"), "rose": Color("#f59a8c"),
}
const SIDE := 0.21
const LOW := Vector3(0.17, -0.27, -0.42)


static func tint(id: String) -> Color:
	return TINTS.get(id, Color.WHITE)


## The frame alone, standing on its lower edge and facing Z.
static func dress(prop: Prop, id: String, parent: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		prop.box(Vector3(0.012, SIDE, 0.004), Vector3(side * (SIDE / 2.0 - 0.006), SIDE / 2.0, 0), "#34373c r0.4 m1", parent)
		prop.box(Vector3(SIDE, 0.012, 0.004), Vector3(0, SIDE / 2.0 + side * (SIDE / 2.0 - 0.006), 0), "#34373c r0.4 m1", parent)
	prop.box(Vector3(0.05, 0.028, 0.004), Vector3(0, SIDE + 0.012, 0), "#d9cfb8 r0.75", parent)
	var gel := StandardMaterial3D.new()
	gel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gel.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	gel.cull_mode = BaseMaterial3D.CULL_DISABLED
	gel.disable_fog = true
	gel.albedo_color = tint(id)
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * (SIDE - 0.02)
	sheet.material = gel
	prop.part(sheet, Vector3(0, SIDE / 2.0, 0), parent).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func make(prop: Prop, id: String) -> Held:
	var held := Held.new(StringName("gel:" + id), id.capitalize() + " gel", Vector3(SIDE, 0.012, SIDE))
	held.data = {"gel": id, "up": false}
	# Dropped, it lies flat. In the hand it stands up.
	var frame := Node3D.new()
	frame.name = "Frame"
	frame.rotation.x = -PI / 2.0
	frame.position = Vector3(0, 0.004, SIDE / 2.0)
	held.add_child(frame)
	dress(prop, id, frame)
	held.pose = _pose(false)
	held.verb = "Look through it"
	held.on_use = func(player: Player) -> void:
		held.data.up = not held.data.up
		held.verb = "Lower it" if held.data.up else "Look through it"
		var from := held.pose
		var to := _pose(held.data.up)
		held.create_tween().tween_method(func(way: float) -> void:
			held.pose = from.interpolate_with(to, way)
			held.basis = held.pose.basis, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_SINE)
		Hands.of(player).describe()
	return held


static func _pose(up: bool) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, -0.095)) if up \
			else Transform3D(Basis.from_euler(Vector3(PI / 2.0 - 0.25, -0.35, 0.1)), LOW)
