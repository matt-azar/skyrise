class_name CathedralGlassRoundel
extends Prop
## A roundel somebody leaded up in the wrong order. Its three rings turn by three brass
## knobs below, and it lights up when the picture is whole.

const STEPS := 8
const NAMES: Array[String] = ["outer ring", "middle ring", "heart"]
const AT := Vector3(0, 1.56, 0.13)

var turned: Array[int] = [3, 6, 2] ## Eighths of a turn. Whole at 0.
var is_whole := false

var _paint: ShaderMaterial
var _knobs: Array[Node3D] = []
var _shown := Vector3.ZERO


func _ready() -> void:
	remember()
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/cathedral/glass_roundel.gdshader")
	_paint.set_shader_parameter(&"painting", load(CathedralGlassThings.SHOP + "roundel.jpg"))
	var pane := part(CathedralGlassThings.quad(Vector2(0.88, 0.88), _paint), AT)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for i: int in 3:
		var at := Vector3((i - 1) * 0.27, 0.92, 0.14)
		var knob := pivot(at)
		var dial := lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.012), Vector2(0.034, 0.02), Vector2(0.03, 0.045), Vector2(0.0, 0.05)], Vector3.ZERO, "#a8843f r0.32 m0.9", knob)
		dial.rotation.x = PI / 2.0
		box(Vector3(0.008, 0.03, 0.004), Vector3(0, 0.03, 0.02), "#33231a r0.5", knob)
		_knobs.append(knob)
		var turn := handle("Turn the " + NAMES[i], Vector3(0.2, 0.2, 0.14), at + Vector3(0, 0, 0.03), func(_player: Player) -> void: _turn(i))
		turn.name = "Knob%d" % i
	_show(0.0)


func _turn(ring: int) -> void:
	turned[ring] = (turned[ring] + 1) % STEPS
	sound("cathedral_glass_ring", AT, -2.0, 0.85 + ring * 0.15)
	var whole := turned.count(0) == 3
	if whole and not is_whole:
		sound("cathedral_glass_done", AT)
		Captions.say(self, "There. A lamp, a boat going home, and a small one behind it.", 4.0)
	is_whole = whole
	_show(0.45)


func _show(seconds: float) -> void:
	var goal := Vector3(turned[0], turned[1], turned[2]) * TAU / STEPS
	for i: int in 3:
		if goal[i] < _shown[i] - 0.01: # Always onward, never back.
			_shown[i] -= TAU
	var glow := 1.25 if is_whole else 0.72
	if seconds <= 0.0:
		_pose(goal)
		_paint.set_shader_parameter(&"glow", glow)
		return
	var change := create_tween().set_parallel()
	change.tween_method(_pose, _shown, goal, seconds).set_trans(Tween.TRANS_SINE)
	change.tween_property(_paint, "shader_parameter/glow", glow, seconds)


func _pose(now: Vector3) -> void:
	_shown = now
	_paint.set_shader_parameter(&"turned", now)
	for i: int in 3:
		_knobs[i].rotation.z = -now[i]


func capture() -> Dictionary:
	return {"turned": turned}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("turned", turned)
	for i: int in mini(kept.size(), 3):
		turned[i] = posmod(int(kept[i]), STEPS)
	is_whole = turned.count(0) == 3
	_show(0.0)
