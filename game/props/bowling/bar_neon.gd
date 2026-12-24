class_name BarNeon
extends BarLight
## "The Eleventh Frame" in bent glass, with a pin and a starburst. One letter has never been quite right.
##
## The origin is at the bottom middle of the panel, against the wall.

const SHAPES_FILE := "res://data/bowling_neon.json"
const GLASS := preload("res://game/props/bowling/bar_neon.gdshader")
const GLOW := preload("res://game/props/bowling/bar_neon_glow.gdshader")
const TUBE_Z := 0.078
const LOOSE := 5 # The n of Eleventh, on its own circuit.

var _tubes: Array[ShaderMaterial] = []
var _loose: ShaderMaterial
var _halo: ShaderMaterial
var _hum: AudioStreamPlayer3D
var _clock: Timer
var _tween: Tween


func _ready() -> void:
	_loose = _build_sign("frame", Vector2(3.6, 1.4), LOOSE)
	lights.append(lamp(Vector3(-0.2, 0.55, 0.9), Color("ff8a4c"), 1.5, 5.0))
	_power(Vector3(0, 0.6, 0.1), 7.0)
	handle("Switch the sign", Vector3(3.5, 1.3, 0.1), Vector3(0, 0.7, 0.08), _on_used)
	set_up()
	add_to_group(&"bowling_sign") # The switches behind the shoe counter.
	_wait_again()


func set_sign(now: bool) -> void:
	if now != on:
		switch(now)
		if now:
			_strike()


func _power(at: Vector3, reach: float) -> void:
	_hum = loop("loop_bowling_bar_neon", at, -26.0, reach)
	_clock = Timer.new()
	_clock.one_shot = true
	_clock.timeout.connect(_flicker)
	add_child(_clock)


func _on_used(_player: Player) -> void:
	sound("breaker", Vector3(0, 0.4, 0.1), -16.0, 1.4)
	switch(not on)
	if on:
		_strike()


func switch(now: bool) -> void:
	super(now)
	if _tween != null:
		_tween.kill()
	_show(1.0 if now else 0.0)
	if now and is_inside_tree():
		_hum.play()
	else:
		_hum.stop()


func _show(amount: float) -> void:
	for paint: ShaderMaterial in _tubes:
		paint.set_shader_parameter(&"power", amount)
	if _halo != null:
		_halo.set_shader_parameter(&"power", amount)


## Cold neon stutters before it catches.
func _strike() -> void:
	_tween = create_tween()
	sound("bowling_bar_flicker", Vector3(0, 0.4, 0.1), -14.0)
	for step: Vector2 in [Vector2(0.15, 0.05), Vector2(0.7, 0.06), Vector2(0.05, 0.1), Vector2(0.8, 0.05), Vector2(0.3, 0.07), Vector2(1.0, 0.0)]:
		_tween.tween_callback(_show.bind(step.x))
		_tween.tween_interval(maxf(step.y, 0.001))


func _wait_again() -> void:
	_clock.start(randf_range(7.0, 24.0))


func _flicker() -> void:
	if on and _loose != null:
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_to(global_position) < 16.0:
			sound("bowling_bar_flicker", Vector3(0, 0.5, 0.1), -24.0, 1.2)
			var letter := create_tween()
			for i: int in 5:
				letter.tween_callback(func() -> void: _loose.set_shader_parameter(&"power", randf_range(0.0, 0.5) if on else 0.0))
				letter.tween_interval(randf_range(0.03, 0.12))
				letter.tween_callback(func() -> void: _loose.set_shader_parameter(&"power", 1.0 if on else 0.0))
				letter.tween_interval(randf_range(0.02, 0.09))
	_wait_again()


## Makes every circuit of a sign, and the light on its panel. One letter of the first circuit can be apart from the rest.
func _build_sign(id: String, size: Vector2, apart: int) -> ShaderMaterial:
	var loose: ShaderMaterial = null
	for circuit: Dictionary in Building.read_json(SHAPES_FILE)[id]:
		var letters: Array = circuit.letters
		if apart >= 0 and loose == null:
			loose = _bend([letters[apart]], circuit)
			letters = letters.slice(0, apart) + letters.slice(apart + 1)
		_bend(letters, circuit)
	_halo = ShaderMaterial.new()
	_halo.shader = GLOW
	_halo.set_shader_parameter(&"shape", load("res://art/textures/bowling/bar_glow_%s.png" % id))
	var quad := QuadMesh.new()
	quad.size = size
	var node := part(quad, Vector3(0, size.y / 2.0, 0.0585))
	node.material_override = _halo
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return loose


## Bends the tubes of some letters. They share one mesh and one circuit.
func _bend(letters: Array, circuit: Dictionary) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = GLASS
	paint.set_shader_parameter(&"tint", Color(String(circuit.tint)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for letter: Array in letters:
		for path: Array in letter:
			var line := PackedVector3Array()
			for point: Array in path:
				line.append(Vector3(point[0], point[1], 0))
			tool.append_from(Shapes.loose(Shapes.tube(line, float(circuit.thick), null, 7)), 0, Transform3D.IDENTITY)
	var node := part(tool.commit(), Vector3(0, 0, TUBE_Z + float(circuit.out)))
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tubes.append(paint)
	return paint
