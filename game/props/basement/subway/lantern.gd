class_name SubwayLantern
extends Prop
## A trackman's oil lantern on a hook. Take it into the tunnel: it needs no power.

const ID := &"subway_lantern"

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	tube([Vector3(0, 0.02, 0), Vector3(0, 0.02, 0.09), Vector3(0, 0.05, 0.1)], 0.006, "#57514b r0.4 m0.8")
	_shown = pivot(Vector3(0, -0.36, 0.09))
	build(_shown, true)
	_handle = handle("Take the lantern", Vector3(0.24, 0.46, 0.24), Vector3(0, -0.18, 0.1), _on_used)
	Blocks.light_from_probes(self)
	if Hands.has(self, ID):
		FloorManager.when_complete(_show.bind(false))


func _on_used(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, ID):
		if not _shown.visible:
			hands.discard()
			_show(true)
	elif _shown.visible:
		hands.take(held())
		_show(false)
		sound("subway_match", Vector3.ZERO, -10.0)
		fact("subway_lantern")
	sound("click", Vector3.ZERO, -12.0, 0.7)


func _show(here: bool) -> void:
	_shown.visible = here
	_handle.prompt = "Take the lantern" if here else "Hang up a lantern"


static func held() -> Held:
	var item := Held.new(ID, "Lantern", Vector3(0.16, 0.3, 0.16))
	item.verb = "Turn the wick"
	item.pose = Transform3D(Basis.IDENTITY, Vector3(0.3, -0.52, -0.55))
	build(item, true)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.16, 0)
	light.light_color = Color("ffbe72")
	light.light_energy = 1.7
	light.omni_range = 9.0
	light.light_bake_mode = Light3D.BAKE_DISABLED
	item.add_child(light)
	item.on_use = func(player: Player) -> void:
		light.visible = not light.visible
		(item.get_node(^"Flame") as Node3D).visible = light.visible
		Sounds.play(player, "subway_match" if light.visible else "click", Vector3.UP, -12.0)
	return item


static func build(parent: Node3D, lit: bool) -> void:
	const PAINT := "#7a2018 r0.45 m0.2"
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.075, 0.055), Vector2(0.045, 0.075), Vector2(0.045, 0.085), Vector2(0, 0.085)]), null, 16)
	tool.append_from(body, 0, Transform3D.IDENTITY)
	tool.append_from(Shapes.lathe(PackedVector2Array([Vector2(0.048, 0), Vector2(0.048, 0.02), Vector2(0.03, 0.05), Vector2(0, 0.055)]), null, 16), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.215, 0)))
	for side: float in [-1.0, 1.0]:
		tool.append_from(Shapes.tube(PackedVector3Array([Vector3(side * 0.07, 0.04, 0), Vector3(side * 0.078, 0.14, 0), Vector3(side * 0.045, 0.24, 0)]), 0.006, null, 6), 0, Transform3D.IDENTITY)
	tool.append_from(Shapes.tube(PackedVector3Array([Vector3(-0.05, 0.24, 0), Vector3(-0.04, 0.34, 0), Vector3(0, 0.37, 0), Vector3(0.04, 0.34, 0), Vector3(0.05, 0.24, 0)]), 0.004, null, 6), 0, Transform3D.IDENTITY)
	tool.set_material(Blocks.material(PAINT))
	var frame := MeshInstance3D.new()
	frame.mesh = tool.commit()
	parent.add_child(frame)
	var globe := MeshInstance3D.new()
	globe.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.036, 0), Vector2(0.055, 0.05), Vector2(0.05, 0.1), Vector2(0.036, 0.13)]), Blocks.material("glass"), 16)
	globe.position.y = 0.085
	globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(globe)
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	flame.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.011, 0.014), Vector2(0.007, 0.034), Vector2(0, 0.055)]), Blocks.material("#ffc870 r0.4 g5"), 8)
	flame.position.y = 0.1
	flame.visible = lit
	parent.add_child(flame)
