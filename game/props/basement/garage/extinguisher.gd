extends Prop
## A fire extinguisher on its hook, facing +Z. It still has something in it.

const ID := &"garage_extinguisher"
const MODEL := "res://art/models/basement_extinguisher/basement_extinguisher.gltf"

var _here: Node3D
var _touch: Interactable


func _ready() -> void:
	box(Vector3(0.42, 1.1, 0.012), Vector3(0, 0.1, 0.006), "#b3230f r0.7")
	words("FIRE", 0.13, Vector3(0, 0.54, 0.014), Color("f2e6c6"), "bold")
	_here = pivot(Vector3(0, -0.32, 0.13))
	_build(_here)
	_touch = handle("Take the extinguisher", Vector3(0.3, 0.75, 0.24), Vector3(0, 0.02, 0.13), _on_used)
	Blocks.light_from_probes(self)


static func _build(parent: Node3D) -> void:
	parent.add_child((load(MODEL) as PackedScene).instantiate())


func _on_used(player: Player) -> void:
	if Hands.has(self, ID):
		Hands.of(player).discard()
		_show(true)
	elif _here.visible:
		Hands.of(player).take(_held())
		_show(false)
	sound("garage_key", Vector3.ZERO, -10.0, 0.5)


func _show(here: bool) -> void:
	_here.visible = here
	_touch.prompt = "Take the extinguisher" if here else "Hang it back up"


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 120 == 0 and not _here.visible and not Hands.has(self, ID):
		_show(true)


func _held() -> Held:
	var item := Held.new(ID, "Fire extinguisher", Vector3(0.17, 0.6, 0.17))
	item.verb = "Spray"
	item.mass = 4.0
	item.pose = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.25, -0.62, -0.55))
	_build(item)
	var cloud := GPUParticles3D.new()
	cloud.name = "Cloud"
	cloud.position = Vector3(0, 0.5, -0.1)
	cloud.amount = 60
	cloud.lifetime = 1.4
	cloud.one_shot = true
	cloud.emitting = false
	cloud.local_coords = false
	var how := ParticleProcessMaterial.new()
	how.direction = Vector3(0, 0.05, -1)
	how.spread = 11.0
	how.initial_velocity_min = 3.0
	how.initial_velocity_max = 5.5
	how.damping_min = 2.5
	how.damping_max = 4.0
	how.gravity = Vector3(0, -0.5, 0)
	how.scale_min = 0.5
	how.scale_max = 1.3
	cloud.process_material = how
	var puff := QuadMesh.new()
	puff.size = Vector2(0.5, 0.5)
	var look := StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.albedo_color = Color(0.85, 0.87, 0.86, 0.16)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	look.albedo_texture = soft
	puff.material = look
	cloud.draw_pass_1 = puff
	item.add_child(cloud)
	item.on_use = func(player: Player) -> void:
		cloud.restart()
		cloud.emitting = true
		Sounds.play(player, "garage_hiss", Vector3(0, 1.0, -0.4), 0.0, 0.8)
	return item
