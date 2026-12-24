class_name LabPrintsExtinguisher
extends Prop
## A carbon dioxide extinguisher of 1962 on its bracket, with its inspection tag. The
## origin is on the wall, at the middle of the bottle. Take it, and it sprays.

const ID := &"lab_prints_extinguisher"
const RED := "#a3231a r0.28 m0.15"

var _here: Node3D
var _touch: Interactable


func _ready() -> void:
	part(LabPrintsMade.mesh("sign_extinguisher", "enamel"), Vector3(0, 0.52, 0.004))
	part(Blocks.box_mesh(Vector3(0.09, 0.5, 0.006), "#86847c r0.45 m0.3"), Vector3(0, 0, 0.003))
	for high: float in [-0.13, 0.12]:
		var band := lathe([Vector2(0.079, 0.0), Vector2(0.082, 0.0), Vector2(0.082, 0.025), Vector2(0.079, 0.025)], Vector3(0, high, 0.09), "#86847c r0.45 m0.3")
		band.visibility_range_end = 12.0
	_here = pivot(Vector3(0, -0.27, 0.09))
	_build(_here)
	_touch = handle("Take the extinguisher", Vector3(0.28, 0.68, 0.24), Vector3(0, 0.03, 0.12), _on_used)
	remember()


static func _build(parent: Node3D) -> void:
	for piece: Array in [
		[Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.076, 0.012), Vector2(0.076, 0.40), Vector2(0.068, 0.44), Vector2(0.045, 0.47), Vector2(0.024, 0.485), Vector2(0.024, 0.51), Vector2(0.0, 0.51)]), Blocks.material(RED)), Vector3.ZERO, Vector3.ZERO],
		[Blocks.rounded_mesh(Vector3(0.036, 0.04, 0.05), 0.006, "#9a8450 r0.35 m0.8"), Vector3(0, 0.528, 0), Vector3.ZERO],
		[Blocks.rounded_mesh(Vector3(0.022, 0.012, 0.15), 0.004, "#26282a r0.5"), Vector3(0, 0.555, 0.045), Vector3.ZERO],
		[Blocks.rounded_mesh(Vector3(0.02, 0.01, 0.13), 0.004, "#26282a r0.5"), Vector3(0, 0.585, 0.05), Vector3(-0.22, 0, 0)],
		[Shapes.tube(PackedVector3Array([Vector3(0.018, 0.53, 0), Vector3(0.07, 0.53, 0.01), Vector3(0.105, 0.48, 0.02), Vector3(0.108, 0.36, 0.02)]), 0.009, Blocks.material("#191919 r0.8"), 8), Vector3.ZERO, Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0.044, 0.0), Vector2(0.047, 0.004), Vector2(0.03, 0.12), Vector2(0.014, 0.23), Vector2(0.012, 0.27), Vector2(0.0, 0.272)]), Blocks.material("#1b1b1b r0.5")), Vector3(0.108, 0.1, 0.02), Vector3.ZERO],
		[LabPrintsMade.mesh("tag_extinguisher"), Vector3(0.0, 0.25, 0.0775), Vector3.ZERO],
	]:
		var node := MeshInstance3D.new()
		node.mesh = piece[0]
		node.position = piece[1]
		node.rotation = piece[2]
		node.visibility_range_end = 25.0
		parent.add_child(node)


func _on_used(player: Player) -> void:
	if Hands.has(self, ID):
		Hands.of(player).discard()
		_show(true)
	elif _here.visible:
		Hands.of(player).take(_held())
		_show(false)
		Captions.say(self, "The tag says it was last inspected on Tuesday, by everybody.")
	else:
		Captions.say(self, "The bracket is empty. The bottle is wherever it was left.")
	sound("lab_prints_clank", Vector3.ZERO, -7.0)


func _show(here: bool) -> void:
	_here.visible = here
	_touch.prompt = "Take the extinguisher" if here else "Hang the extinguisher here"


func capture() -> bool:
	return _here.visible


## One left lying somewhere is back on its bracket the next time.
func restore(_state: Variant) -> void:
	_show(not Hands.has(self, ID))


func _held() -> Held:
	var item := Held.new(ID, "Fire extinguisher", Vector3(0.18, 0.6, 0.18))
	item.verb = "Spray"
	item.mass = 5.0
	item.pose = Transform3D(Basis(Vector3.UP, 2.6), Vector3(0.24, -0.62, -0.55))
	_build(item)
	var cloud := GPUParticles3D.new()
	cloud.name = "Cloud"
	cloud.position = Vector3(0, 0.5, 0)
	cloud.basis = item.pose.basis.inverse()
	cloud.amount = 50
	cloud.lifetime = 1.3
	cloud.one_shot = true
	cloud.emitting = false
	cloud.local_coords = false
	var how := ParticleProcessMaterial.new()
	how.direction = Vector3(-0.12, 0.08, -1)
	how.spread = 9.0
	how.initial_velocity_min = 3.0
	how.initial_velocity_max = 5.0
	how.damping_min = 2.5
	how.damping_max = 4.0
	how.gravity = Vector3(0, -0.7, 0)
	how.scale_min = 0.5
	how.scale_max = 1.2
	cloud.process_material = how
	var look := StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.albedo_color = Color(0.92, 0.94, 0.95, 0.16)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	look.albedo_texture = soft
	var puff := QuadMesh.new()
	puff.size = Vector2(0.45, 0.45)
	puff.material = look
	cloud.draw_pass_1 = puff
	item.add_child(cloud)
	item.on_use = func(player: Player) -> void:
		cloud.restart()
		cloud.emitting = true
		Sounds.play(player, "lab_prints_spray", Vector3(0, 1.0, -0.4), -4.0)
	return item
