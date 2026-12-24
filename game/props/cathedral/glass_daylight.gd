class_name CathedralGlassDaylight
extends Prop
## Two old lights in a cabinet, with a crank that turns the day behind them.

const TIMES: Array[Array] = [ # Name, color, brightness, what to notice
	["Noon", "fff6e4", 1.35, "Noon. The reds shout and the whites burn."],
	["Evening", "ffc08a", 0.95, "Evening. The gold has its hour."],
	["Dusk", "6f8fe0", 0.62, "Dusk. The reds go out first. The blues stay up."],
	["Night", "8a6a44", 0.16, "Night. Now it is a picture for people outside."],
	["Dawn", "c4d4ff", 0.8, "Dawn. The blues are up before anyone."],
]

var hour := 0

var _paint: ShaderMaterial
var _crank: Node3D


func _ready() -> void:
	remember()
	_paint = CathedralGlassThings.shining(CathedralGlass.FOLDER + "aisle_5.jpg", 1.0, Color.WHITE, Rect2(0.045, 0.27, 0.91, 0.71))
	var pane := part(CathedralGlassThings.quad(Vector2(0.98, 1.16), _paint), Vector3(0, 1.52, 0.128))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_crank = pivot(Vector3(0.36, 0.78, 0.15))
	_crank.rotation.z = 0.0
	tube([Vector3(0, 0, 0), Vector3(0, 0, 0.05), Vector3(0, 0.1, 0.05)], 0.008, "#a8843f r0.32 m0.9", _crank)
	cylinder(0.014, 0.05, Vector3(0, 0.1, 0.085), "#33231a r0.5", _crank).rotation.x = PI / 2.0
	var turn := handle("Turn the day", Vector3(0.95, 0.24, 0.16), Vector3(0, 0.8, 0.2), func(_player: Player) -> void: _turn())
	turn.name = "Crank"
	_show(0.0)


func _turn() -> void:
	hour = (hour + 1) % TIMES.size()
	sound("cathedral_glass_shutter", _crank.position)
	create_tween().tween_property(_crank, "rotation:z", _crank.rotation.z - TAU, 1.1).set_trans(Tween.TRANS_SINE)
	_show(1.2)
	Captions.say(self, String(TIMES[hour][3]), 3.5)


func _show(seconds: float) -> void:
	var color := Color(String(TIMES[hour][1]))
	var glow := float(TIMES[hour][2])
	if seconds <= 0.0:
		_paint.set_shader_parameter(&"color", color)
		_paint.set_shader_parameter(&"glow", glow)
		return
	var change := create_tween().set_parallel()
	change.tween_property(_paint, "shader_parameter/color", color, seconds)
	change.tween_property(_paint, "shader_parameter/glow", glow, seconds)


func capture() -> Dictionary:
	return {"hour": hour}


func restore(state: Dictionary) -> void:
	hour = clampi(int(state.get("hour", 0)), 0, TIMES.size() - 1)
	_show(0.0)
