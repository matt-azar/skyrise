extends BarLight
## A small amber lamp for a table, like a candle in a glass.

const REACH := 1.5

var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	var shade := BarMesh.shared("lamp shade", func() -> Mesh: return Shapes.lathe(PackedVector2Array([Vector2(0.026, 0.0), Vector2(0.036, 0.014), Vector2(0.041, 0.04), Vector2(0.038, 0.072), Vector2(0.03, 0.098), Vector2(0.0285, 0.098), Vector2(0.036, 0.07), Vector2(0.039, 0.04), Vector2(0.034, 0.016)]), null, 24))
	var flame := BarMesh.shared("lamp flame", func() -> Mesh: return Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.007, 0.006), Vector2(0.009, 0.016), Vector2(0.005, 0.034), Vector2(0, 0.046)]), null, 12))
	var candle := BarMesh.shared("lamp candle", func() -> Mesh: return Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.018, 0.024), Vector2(0, 0.024)]), null, 16))
	var glass := part(shade, Vector3(0, 0.014, 0))
	var amber := bulb(Color(0.95, 0.42, 0.08, 0.55), 0.55)
	amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amber.roughness = 0.1
	glass.material_override = amber
	part(candle, Vector3(0, 0.014, 0)).material_override = Blocks.material("#efe2c6 r0.6")
	part(flame, Vector3(0, 0.039, 0)).material_override = bulb(Color("ffc877"), 3.0)
	for node: Node in get_children():
		if node is MeshInstance3D:
			(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := lamp(Vector3(0, 0.13, 0), Color("ff9c48"), 0.55, REACH)
	light.distance_fade_begin = 9.0
	light.distance_fade_length = 3.0
	light.light_specular = 0.6
	lights.append(light)
	_handle = handle("", Vector3(0.11, 0.14, 0.11), Vector3(0, 0.065, 0), func(_player: Player) -> void:
		sound("click", Vector3.ZERO, -14.0, 1.3)
		switch(not on)
		_settle())
	set_up()


func switch(now: bool) -> void:
	super(now)
	_handle.prompt = "Turn off the lamp" if now else "Turn on the lamp"


## The light wavers for a moment after it is lit, then holds still.
func _settle() -> void:
	if _tween != null:
		_tween.kill()
	if on:
		_tween = create_tween()
		_tween.tween_method(func(time: float) -> void: lights[0].light_energy = brightness[0] * (1.0 - 0.3 * absf(sin(time * 23.0)) * (1.0 - time)), 0.0, 1.0, 1.0)
