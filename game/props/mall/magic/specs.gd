extends Held
## Cardboard X-ray specs. They show what is usually left out.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const TINT := "shader_type canvas_item;
void fragment() {
	vec2 at = UV - vec2(0.5);
	at.x *= 1.78;
	float side = sign(at.x);
	vec2 eye = at - vec2(side * 0.36, 0.0);
	float edge = smoothstep(0.40, 0.44, length(eye * vec2(0.92, 1.0)));
	float ring = smoothstep(0.35, 0.5, fract(length(eye) * 16.0 - TIME * 0.4)) * smoothstep(0.2, 0.42, length(eye));
	vec3 glass = side < 0.0 ? vec3(0.85, 0.1, 0.12) : vec3(0.1, 0.3, 0.8);
	COLOR = vec4(mix(glass, vec3(0.93, 0.9, 0.84), edge), max(edge, 0.10 + 0.13 * ring));
}"

var _worn := false
var _glass: CanvasLayer
var _eyes: Camera3D


func _init() -> void:
	super(&"mall_specs", "X-ray specs", Vector3(0.15, 0.05, 0.1))
	var join := Kit.Join.new()
	for side: float in [-1.0, 1.0]:
		join.box(Vector3(0.062, 0.045, 0.002), Vector3(side * 0.036, 0.024, 0.04), "#f4f0e6 r0.8")
		join.cylinder(0.018, 0.0026, Vector3(side * 0.036, 0.024, 0.04), "#c83038 r0.3" if side < 0.0 else "#2a58a8 r0.3", Vector3(PI / 2.0, 0, 0))
		join.cylinder(0.005, 0.003, Vector3(side * 0.036, 0.024, 0.04), "#f4f0e6 r0.8", Vector3(PI / 2.0, 0, 0))
		join.box(Vector3(0.002, 0.014, 0.1), Vector3(side * 0.067, 0.034, -0.01), "#f4f0e6 r0.8")
	join.box(Vector3(0.02, 0.014, 0.002), Vector3(0, 0.032, 0.04), "#f4f0e6 r0.8")
	var node := MeshInstance3D.new()
	node.mesh = join.done()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 14.0
	add_child(node)
	pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.3, 0)), Vector3(0.13, -0.2, -0.4))
	verb = "Put on"
	on_use = func(player: Player) -> void:
		_wear(player, not _worn)
		Hands.of(player).describe()


func _wear(player: Player, now: bool) -> void:
	_worn = now
	verb = "Take off" if now else "Put on"
	get_child(0).set(&"visible", not now)
	Sounds.play(self, "page", Vector3.ZERO, -12.0, 1.3)
	_eyes = player.camera
	_eyes.set_cull_mask_value(Theater.ONLY_ON_FILM, now)
	if now:
		_glass = CanvasLayer.new()
		_glass.layer = 0
		var pane := ColorRect.new()
		pane.set_anchors_preset(Control.PRESET_FULL_RECT)
		pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = Shader.new()
		material.shader.code = TINT
		pane.material = material
		_glass.add_child(pane)
		add_child(_glass)
	elif _glass != null:
		_glass.queue_free()
		_glass = null


func _exit_tree() -> void: # Put down, swapped or left behind.
	if _worn:
		_worn = false
		verb = "Put on"
		get_child(0).set(&"visible", true)
		if is_instance_valid(_eyes):
			_eyes.set_cull_mask_value(Theater.ONLY_ON_FILM, false)
		if _glass != null:
			_glass.queue_free()
			_glass = null
