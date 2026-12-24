class_name AirportAshtray
extends Prop
## A standing ashtray. In one of them a cigarette is still going.

@export var lit := false

var _ember: MeshInstance3D
var _smoke: MeshInstance3D


func _ready() -> void:
	if not lit:
		return
	var at := Vector3(0.03, 0.628, 0.04)
	var stub := pivot(at)
	stub.rotation = Vector3(0, 0.7, 0.16)
	cylinder(0.004, 0.045, Vector3(-0.022, 0, 0), "#f0ece0 r0.8", stub).rotation.z = PI / 2.0
	cylinder(0.0042, 0.02, Vector3(-0.054, 0, 0), "#c08a4a r0.8", stub).rotation.z = PI / 2.0
	_ember = cylinder(0.0042, 0.006, Vector3(0.003, 0, 0), "#ff5a1e g2.5", stub)
	_ember.rotation.z = PI / 2.0
	_smoke = part(QuadMesh.new(), at + Vector3(0.004, 0.47, 0))
	(_smoke.mesh as QuadMesh).size = Vector2(0.3, 0.95)
	var wisp := ShaderMaterial.new()
	wisp.shader = load("res://game/props/airport/wisp.gdshader") as Shader
	_smoke.material_override = wisp
	handle("Put it out", Vector3(0.24, 0.12, 0.24), Vector3(0, 0.66, 0), func(_player: Player) -> void:
		if not _smoke.visible:
			return
		sound("airport_cloth", at, -14.0, 1.6)
		_burn(false)
		Captions.say(self, "It goes out."))
	var watch := Timer.new()
	watch.wait_time = 2.0
	watch.autostart = true
	watch.timeout.connect(func() -> void:
		if not _smoke.visible and not AirportKit.watched(self, to_global(at)):
			_burn(true))
	add_child(watch)


func _burn(on: bool) -> void:
	_smoke.visible = on
	_ember.visible = on
