extends Prop
## Three orchids on a stand, which is in the data, and an atomizer to mist them with.
## They open a little further each time, until they have had enough.

const TOP := 0.8
const ENOUGH := 3
const PLACES: Array[Vector3] = [Vector3(-0.34, TOP, -0.02), Vector3(0.02, TOP, -0.05), Vector3(0.36, TOP, 0.0)]
const NOTES: Array[String] = ["The white one opens another flower. It had been keeping it back.", "They lean toward the bottle.", "They have had enough. One of them bowed.", "Not another drop. They have a figure to think of."]

var misted := 0

var _plants: Array[Node3D] = []
var _bottle: Node3D
var _bulb: Node3D
var _puff: GPUParticles3D
var _busy := false


func _ready() -> void:
	remember()
	for i: int in PLACES.size():
		var stand := pivot(PLACES[i])
		var radius := GreenhousePlants.pot_radius("moth_orchid") * 1.05
		lathe([Vector2(0, 0), Vector2(radius * 0.7, 0), Vector2(radius * 0.76, 0.01), Vector2(radius, radius * 1.1), Vector2(radius * 1.1, radius * 1.45), Vector2(radius * 1.02, radius * 1.45), Vector2(radius * 0.9, radius * 1.25), Vector2(0, radius * 1.3)], Vector3.ZERO, "#1f6468 r0.2" if i != 1 else "#efeadd r0.22", stand)
		lathe([Vector2(0, radius * 1.31), Vector2(radius * 0.95, radius * 1.28)], Vector3.ZERO, "#4a3524 r0.95", stand)
		var plant := pivot(Vector3(0, radius * 1.25, 0), stand)
		part(GreenhousePlants.grow("moth_orchid", i + 1, 1.0), Vector3.ZERO, plant)
		plant.rotation.y = [0.5, 0.1, -0.5][i]
		_plants.append(plant)
		await FloorManager.breathe(self)
	_bottle = pivot(Vector3(0.18, TOP, 0.14))
	lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.032, 0.016), Vector2(0.026, 0.045), Vector2(0.01, 0.058), Vector2(0.01, 0.066), Vector2(0, 0.066)], Vector3.ZERO, "#5f9f9c r0.05 a0.6", _bottle)
	lathe([Vector2(0.011, 0.062), Vector2(0.014, 0.066), Vector2(0.011, 0.084), Vector2(0, 0.088)], Vector3.ZERO, "#c79a4e r0.28 m0.9", _bottle)
	tube([Vector3(0, 0.078, 0), Vector3(0, 0.08, -0.028)], 0.0028, "#c79a4e r0.28 m0.9", _bottle)
	tube([Vector3(0, 0.076, 0), Vector3(0.01, 0.076, 0.03), Vector3(0.018, 0.05, 0.05), Vector3(0.016, 0.03, 0.062)], 0.0035, "#4b2440 r0.8", _bottle)
	_bulb = pivot(Vector3(0.016, 0.022, 0.066), _bottle)
	part(Shapes.sphere(Vector3(0.034, 0.03, 0.044), Blocks.material("#4b2440 r0.8"), 14), Vector3.ZERO, _bulb)
	_make_puff()
	handle("Mist the orchids", Vector3(0.14, 0.14, 0.18), _bottle.position + Vector3(0, 0.06, 0.02), func(_player: Player) -> void: mist())
	handle("Look at the orchids", Vector3(0.95, 0.4, 0.2), Vector3(0, TOP + 0.32, -0.05), func(_player: Player) -> void:
		Captions.say(self, "Moth orchids. They face whoever is speaking." if misted < ENOUGH else "All open. They look as if they had just been told something."))
	_show()
	Blocks.light_from_probes(self)


func _make_puff() -> void:
	_puff = GPUParticles3D.new()
	_puff.amount = 26
	_puff.lifetime = 1.5
	_puff.one_shot = true
	_puff.explosiveness = 0.85
	_puff.emitting = false
	_puff.position = Vector3(0, 0.082, -0.035)
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3(0, 0.75, -0.45)
	way.spread = 26.0
	way.initial_velocity_min = 0.35
	way.initial_velocity_max = 0.8
	way.damping_min = 0.5
	way.damping_max = 0.8
	way.gravity = Vector3(0, -0.12, 0)
	way.scale_min = 0.5
	way.scale_max = 1.2
	way.color = Color(1, 1, 1, 1)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	way.color_ramp = ramp
	_puff.process_material = way
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = GreenhouseParts.puff()
	paint.albedo_color = Color(0.85, 0.92, 0.94, 0.3)
	paint.vertex_color_use_as_albedo = true
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.13
	quad.material = paint
	_puff.draw_pass_1 = quad
	_puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bottle.add_child(_puff)


func mist() -> void:
	if _busy:
		return
	_busy = true
	misted += 1
	var target := PLACES[(misted - 1) % 3]
	var home := _bottle.position
	var pump := create_tween()
	pump.tween_property(_bottle, ^"position", Vector3(target.x + 0.05, TOP + 0.05, 0.16), 0.25).set_trans(Tween.TRANS_SINE)
	pump.tween_callback(func() -> void:
		sound("restaurant_salon_mist", _bottle.position, -8.0)
		_puff.restart())
	pump.tween_property(_bulb, ^"scale", Vector3(0.6, 0.6, 0.9), 0.09)
	pump.tween_property(_bulb, ^"scale", Vector3.ONE, 0.25)
	pump.tween_interval(0.3)
	pump.tween_property(_bottle, ^"position", home, 0.25).set_trans(Tween.TRANS_SINE)
	if misted <= ENOUGH:
		for plant: Node3D in _plants:
			create_tween().tween_property(plant, ^"scale", Vector3.ONE * _bloom(), 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Captions.say(self, NOTES[mini(misted - 1, NOTES.size() - 1)])
	await pump.finished
	_busy = false


func _bloom() -> float:
	return 0.86 + 0.07 * mini(misted, ENOUGH)


func _show() -> void:
	for plant: Node3D in _plants:
		plant.scale = Vector3.ONE * _bloom()


func capture() -> Variant:
	return {"misted": misted}


func restore(state: Variant) -> void:
	misted = mini(int((state as Dictionary).get("misted", 0)), ENOUGH)
	_show()
