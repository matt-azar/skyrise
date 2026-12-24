extends Prop
## The powder table: bulbs around the glass, three scents to try, and a puff.

const SCENTS: Array[Array] = [
	["Blue Hour", "Blue Hour. Violets, and somebody's good coat.", "#3a4f9a r0.05 a0.75", 0.0],
	["After Rain", "After Rain. Wet pavement and lilac.", "#7fb0a0 r0.05 a0.75", 0.12],
	["Second Encore", "Second Encore. Amber. It stays all night.", "#c98a3a r0.05 a0.75", 0.24],
]
const BULB_ON := "#ffd9a0 g2.4"
const BULB_OFF := "#d8d0c0 r0.2"
const FROM := Vector3(-0.42, 0.775, 0.05)

var lit := true
var wearing := ""

var _bulbs: MultiMeshInstance3D
var _light: OmniLight3D
var _switch: Interactable
var _puff: Node3D


func _ready() -> void:
	remember()
	var mesh := Shapes.sphere(Vector3.ONE * 0.042, null, 14)
	_bulbs = MultiMeshInstance3D.new()
	_bulbs.multimesh = MultiMesh.new()
	_bulbs.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_bulbs.multimesh.mesh = mesh
	var spots: Array[Vector3] = []
	for i: int in 5:
		for side: float in [-1.0, 1.0]:
			spots.append(Vector3(side * 0.47, 1.06 + i * 0.17, -0.145))
	for i: int in 5:
		spots.append(Vector3(-0.32 + i * 0.16, 1.86, -0.145))
	_bulbs.multimesh.instance_count = spots.size()
	for i: int in spots.size():
		_bulbs.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
	add_child(_bulbs)
	_light = lamp(Vector3(0, 1.5, 0.15), Color("ffd9a0"), 0.9, 2.6)
	_switch = handle("", Vector3(1.0, 0.9, 0.05), Vector3(0, 1.45, -0.15), func(_by: Player) -> void:
		sound("click", Vector3(0.4, 1.0, -0.1), -12.0, 1.2)
		_put(not lit))
	for i: int in SCENTS.size():
		_add_scent(i)
	_puff = pivot(Vector3(0.36, 0.79, 0.04))
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.056, 0.012), Vector2(0.05, 0.03), Vector2(0, 0.034)], Vector3.ZERO, "#e8c7bd r0.98", _puff)
	tube([Vector3(-0.012, 0.034, 0), Vector3(-0.014, 0.05, 0), Vector3(0, 0.044, 0), Vector3(0.014, 0.05, 0), Vector3(0.012, 0.034, 0)], 0.003, "#d9694f r0.55", _puff)
	handle("Powder your nose", Vector3(0.15, 0.12, 0.15), Vector3(0.36, 0.82, 0.04), func(_by: Player) -> void:
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_puff, ^"position", Vector3(0.3, 1.02, 0.18), 0.25)
		tween.tween_callback(func() -> void:
			sound("tv_makeup_puff", _puff.position, -8.0)
			_cloud(_puff.position, Color("f3ddd2"), 0.2))
		tween.tween_property(_puff, ^"position", Vector3(0.36, 0.79, 0.04), 0.4))
	_put(true)


func capture() -> Variant:
	return {"lit": lit, "wearing": wearing}


func restore(state: Variant) -> void:
	wearing = String((state as Dictionary).get("wearing", ""))
	_put(bool((state as Dictionary).get("lit", true)))


func _put(now: bool) -> void:
	lit = now
	_switch.prompt = "Turn off the bulbs" if now else "Turn on the bulbs"
	_bulbs.material_override = Blocks.material(BULB_ON if now else BULB_OFF)
	_light.light_energy = 0.9 if now else 0.0


## A cut bottle, a rubber bulb in silk net, and what comes out of them.
func _add_scent(i: int) -> void:
	var bottle := pivot(FROM + Vector3(float(SCENTS[i][3]), 0, 0))
	var wide := 0.03 - 0.003 * i
	lathe([Vector2(0, 0), Vector2(wide, 0), Vector2(wide * 1.2, 0.02), Vector2(wide, 0.045 + i * 0.012), Vector2(0.009, 0.062 + i * 0.012), Vector2(0, 0.062 + i * 0.012)], Vector3.ZERO, SCENTS[i][2], bottle)
	var top := 0.062 + i * 0.012
	cylinder(0.01, 0.022, Vector3(0, top + 0.011, 0), "#b8924e r0.32 m0.9", bottle)
	tube([Vector3(0, top + 0.014, 0.0), Vector3(0, top + 0.014, 0.024)], 0.003, "#b8924e r0.32 m0.9", bottle)
	tube([Vector3(0.008, top + 0.014, 0), Vector3(0.03, top + 0.012, 0.004), Vector3(0.042, top - 0.02, 0.012), Vector3(0.046, 0.026, 0.018)], 0.0028, "#d9694f r0.55", bottle)
	var bulb := part(Shapes.sphere(Vector3(0.032, 0.032, 0.042), Blocks.material("#d9694f r0.55")), Vector3(0.046, 0.017, 0.02), bottle)
	handle("Try " + String(SCENTS[i][0]), Vector3(0.11, 0.13, 0.13), Vector3(0.012, 0.05, 0.01), func(_by: Player) -> void:
		var tween := create_tween()
		tween.tween_property(bulb, ^"scale", Vector3(0.6, 0.8, 1.05), 0.08)
		tween.tween_property(bulb, ^"scale", Vector3.ONE, 0.25)
		sound("jazz_gallery_atomizer", bottle.position, -10.0, 1.0 + i * 0.05)
		_cloud(bottle.position + Vector3(0, top + 0.02, 0.09), Color("dfe6f2"), 0.13)
		wearing = SCENTS[i][0]
		fact("jazz_perfume")
		Captions.say(self, SCENTS[i][1]), bottle)


func _cloud(at: Vector3, color: Color, across: float) -> void:
	var haze := StandardMaterial3D.new()
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color(color, 0.0)
	haze.rim_enabled = false
	for i: int in 5:
		var one := part(Shapes.sphere(Vector3.ONE * across * randf_range(0.5, 0.9), haze, 12), at + Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-0.4, 1)) * across * 0.35)
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.scale = Vector3.ONE * 0.2
		var grow := create_tween().set_parallel()
		grow.tween_property(one, ^"scale", Vector3.ONE * randf_range(1.1, 1.7), 1.1).set_ease(Tween.EASE_OUT)
		grow.tween_property(one, ^"position:y", one.position.y + 0.06, 1.1)
		grow.chain().tween_callback(one.queue_free)
	var fade := create_tween()
	fade.tween_property(haze, ^"albedo_color:a", 0.09, 0.12)
	fade.tween_property(haze, ^"albedo_color:a", 0.0, 0.95)
