class_name BasementTorch
extends Prop
## A flashlight on a hook. Any hook takes it back, and it keeps working when the
## power is off.

const ID := &"flashlight"

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	box(Vector3(0.09, 0.3, 0.012), Vector3(0, 0, 0.006), "#8f2f22 r0.6")
	tube([Vector3(0, 0.09, 0.01), Vector3(0, 0.09, 0.06), Vector3(0, 0.12, 0.07)], 0.004, "metal")
	_shown = pivot(Vector3(0, 0.06, 0.05))
	_shown.rotation.x = -PI / 2.0
	_build(_shown)
	_handle = handle("Take the flashlight", Vector3(0.16, 0.34, 0.14), Vector3(0, 0, 0.06), _on_used)
	Blocks.light_from_probes(self)


static func held() -> Held:
	var item := Held.new(ID, "Flashlight", Vector3(0.06, 0.06, 0.2))
	item.verb = "Switch"
	item.pose = Transform3D(Basis.IDENTITY, Vector3(0.24, -0.24, -0.42))
	_build(item)
	var beam := SpotLight3D.new()
	beam.name = "Beam"
	beam.position = Vector3(0, 0.03, -0.13)
	beam.light_color = Color("fff1d6")
	beam.light_energy = 7.0
	beam.spot_range = 26.0
	beam.spot_angle = 27.0
	beam.spot_angle_attenuation = 1.6
	beam.light_bake_mode = Light3D.BAKE_DISABLED
	beam.shadow_enabled = true
	beam.shadow_bias = 0.05
	item.add_child(beam)
	item.on_use = func(player: Player) -> void:
		beam.visible = not beam.visible
		Sounds.play(player, "switch", Vector3.UP, -14.0, 1.3)
	return item


func _on_used(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, ID):
		hands.discard()
		_show(true)
	elif _shown.visible:
		hands.take(held())
		_show(false)
	sound("click", Vector3.ZERO, -10.0)


func _show(here: bool) -> void:
	_shown.visible = here
	_handle.prompt = "Take the flashlight" if here else "Hang up the flashlight"


func _physics_process(_delta: float) -> void:
	# Taken away for good, so there is another one here next time.
	if not _shown.visible and not Hands.has(self, ID) and Engine.get_physics_frames() % 60 == 0:
		_show(true)


static func _build(parent: Node3D) -> void:
	var turned := Basis(Vector3.RIGHT, -PI / 2.0)
	for part: Array in [[0.017, 0.13, 0.03, "plastic_black"], [0.026, 0.045, -0.055, "plastic_black"], [0.022, 0.004, -0.0785, "#fff4dc r0.2 g1.5"]]:
		var node := MeshInstance3D.new()
		node.mesh = Blocks.cylinder_mesh(Vector3(part[0] * 2.0, part[1], part[0] * 2.0), part[3])
		node.transform = Transform3D(turned, Vector3(0, 0.03, part[2]))
		parent.add_child(node)
