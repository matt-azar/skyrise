class_name MobyDeepTable
extends Prop
## The table, chair and lamp of a cabin that is not here, set out on the bed as
## if the captain had stepped out. The lamp burns under water.

const LAMP_AT := Vector3(0.46, 0.75, 0.16)
const COLOR := Vector3(1.0, 0.52, 0.19)

var lit := true

var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _bubbles: CPUParticles3D
var _wick: Interactable


func _ready() -> void:
	MobyDeep.add(self, "table", MobyDeep.thing(0.12))
	MobyDeep.add(self, "chair", MobyDeep.thing(0.12), Vector3(0, 0, -0.78))
	MobyDeep.add(self, "lamp", MobyDeep.thing(0.9), LAMP_AT, Vector3(0, 30, 0))
	var fire := MobyDeep.water("thing", {&"glow": Vector3(5.0, 2.3, 0.6)})
	for x: float in [-0.012, 0.012]:
		_flames.append(MobyDeep.add(self, "flame", fire, LAMP_AT + Vector3(x, 0.215, 0).rotated(Vector3.UP, deg_to_rad(30))))
	_light = lamp(LAMP_AT + Vector3(0, 0.35, 0), Color("ffb066"), 0.7, 3.2)
	_bubbles = CPUParticles3D.new()
	_bubbles.position = LAMP_AT + Vector3(0, 0.27, 0)
	_bubbles.amount = 7
	_bubbles.lifetime = 4.5
	_bubbles.preprocess = 4.0
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 7.0
	_bubbles.gravity = Vector3(0, 0.12, 0)
	_bubbles.initial_velocity_min = 0.2
	_bubbles.initial_velocity_max = 0.4
	_bubbles.scale_amount_min = 0.4
	_bubbles.mesh = Shapes.sphere(Vector3.ONE * 0.011, Blocks.material("#c89a62 r0.2"), 8)
	_bubbles.visibility_range_end = 9.0
	add_child(_bubbles)
	_wick = handle("Turn down the lamp", Vector3(0.2, 0.32, 0.2), LAMP_AT + Vector3(0, 0.15, 0), func(_player: Player) -> void:
		_show(not lit)
		sound("moby_deep_wick", LAMP_AT, -6.0))
	remember()
	_show(lit)


func _show(now: bool) -> void:
	lit = now
	for flame: MeshInstance3D in _flames:
		flame.visible = now
	_light.visible = now
	_bubbles.emitting = now
	_wick.prompt = "Turn down the lamp" if now else "Turn up the lamp"
	MobyDeep.set_lamp(MobyDeep.Lamp.TABLE, to_global(LAMP_AT + Vector3(0, 0.3, 0)), 7.5 if now else 0.0, COLOR * 1.15)


func capture() -> Dictionary:
	return {"lit": lit}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("lit", lit)))
