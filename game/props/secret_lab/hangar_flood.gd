class_name LabHangarFlood
extends Prop
## A pair of floodlights on a stand, turned on the Article. Its head can be swung.

const TURNS: Array[float] = [0.0, 35.0, -35.0]

var on := true
var aim := 0

var _head: Node3D
var _faces: Array[MeshInstance3D] = []
var _light: SpotLight3D
var _switch: Interactable


func _ready() -> void:
	remember()
	_head = pivot(Vector3(0, 2.05, 0))
	var made := BowlingAssembly.new()
	made.box(Vector3(0.95, 0.04, 0.05), Vector3.ZERO, LabHangarKit.STEEL)
	for x: float in [-0.27, 0.27]:
		made.lathe([Vector2(0.05, 0), Vector2(0.09, 0.03), Vector2(0.17, 0.16), Vector2(0.18, 0.24), Vector2(0.17, 0.24), Vector2(0.15, 0.17), Vector2(0, 0.1)], Vector3(x, 0.06, -0.06), LabHangarKit.SAND, Vector3(98, 0, 0), 22)
		made.box(Vector3(0.012, 0.12, 0.05), Vector3(x - 0.19, 0.05, 0), LabHangarKit.STEEL)
		made.box(Vector3(0.012, 0.12, 0.05), Vector3(x + 0.19, 0.05, 0), LabHangarKit.STEEL)
	part(made.build(), Vector3.ZERO, _head)
	for x: float in [-0.27, 0.27]:
		var glass := cylinder(0.165, 0.01, Vector3(x, 0.033, 0.155), "#d8d2bd r0.2", _head)
		glass.rotation_degrees.x = 98.0
		_faces.append(glass)
	_light = SpotLight3D.new()
	_light.position = Vector3(0, 0.03, 0.25)
	_light.rotation_degrees = Vector3(-6, 180, 0)
	_light.light_color = Color("ffe6bd")
	_light.light_energy = 2.2
	_light.spot_range = 9.0
	_light.spot_angle = 38.0
	_light.light_specular = 0.3
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 18.0
	_light.distance_fade_length = 6.0
	_head.add_child(_light)
	_switch = handle("", Vector3(0.24, 0.3, 0.2), Vector3(0, 1.05, 0.06), func(_player: Player) -> void:
		sound("lab_hangar_breaker", Vector3(0, 1.1, 0), -10.0, 1.3)
		_show(not on))
	handle("Swing the lamps", Vector3(0.9, 0.5, 0.4), Vector3(0, 1.75, 0.05), func(_player: Player) -> void:
		aim = (aim + 1) % TURNS.size()
		sound("subway_ratchet", Vector3(0, 1.9, 0), -12.0)
		create_tween().tween_property(_head, "rotation_degrees:y", TURNS[aim], 0.7).set_trans(Tween.TRANS_SINE))
	_show(true)


func _show(now: bool) -> void:
	on = now
	_light.visible = now
	for glass: MeshInstance3D in _faces:
		glass.material_override = Blocks.material("#ffe9c4 g3") if now else null
	_switch.prompt = "Turn %s the floodlights" % ("off" if now else "on")


func capture() -> Variant:
	return {"on": on, "aim": aim}


func restore(state: Variant) -> void:
	aim = int(state.get("aim", 0)) % TURNS.size()
	_head.rotation_degrees.y = TURNS[aim]
	_show(bool(state.get("on", true)))
