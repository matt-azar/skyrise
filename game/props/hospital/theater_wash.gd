extends Prop
## The washstand: water from the jug to the basin, a wash, and the pail underneath.

const BASIN := Vector3(0.08, 0.79, 0.02)

var water := 0.0

var _jug: Node3D
var _surface: MeshInstance3D
var _stream: MeshInstance3D
var _pour: Interactable
var _wash: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_jug = pivot(Vector3(-0.17, 0.79, -0.08))
	lathe([Vector2(0, 0.0), Vector2(0.055, 0.0), Vector2(0.06, 0.012), Vector2(0.085, 0.08), Vector2(0.088, 0.13), Vector2(0.06, 0.2), Vector2(0.045, 0.24), Vector2(0.055, 0.29), Vector2(0.06, 0.295), Vector2(0.05, 0.29), Vector2(0.04, 0.24), Vector2(0.0, 0.2)], Vector3.ZERO, "#ece9de r0.12", _jug)
	lathe([Vector2(0.0885, 0.115), Vector2(0.0895, 0.12), Vector2(0.0885, 0.135), Vector2(0.086, 0.14)], Vector3.ZERO, "#17307f r0.2", _jug)
	tube([Vector3(-0.05, 0.265, 0), Vector3(-0.105, 0.26, 0), Vector3(-0.13, 0.2, 0), Vector3(-0.115, 0.13, 0), Vector3(-0.083, 0.1, 0)] as Array[Vector3], 0.0085, "#ece9de r0.12", _jug)
	part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.032, 0.034), Vector2(0, 0.03)]), 0.05, Blocks.material("#ece9de r0.12")), Vector3(0.045, 0.262, 0), _jug)
	_surface = cylinder(0.16, 0.002, BASIN + Vector3(0, 0.05, 0), "#9fc0c8 r0.03 a0.45")
	_stream = cylinder(0.006, 0.3, BASIN + Vector3(-0.02, 0.24, 0), "#d8ecf4 r0.05 a0.5")
	_stream.hide()
	_pour = handle("Pour some water", Vector3(0.22, 0.34, 0.22), Vector3(-0.18, 0.94, -0.06), func(_by: Player) -> void: _fill())
	_wash = handle("", Vector3(0.36, 0.14, 0.34), BASIN + Vector3(0.02, 0.08, 0.04), func(_by: Player) -> void: _splash())
	_show()


func _fill() -> void:
	if _busy:
		return
	if water >= 0.99: # The basin is full, so it goes in the pail.
		sound("hotel_drain", BASIN, -12.0)
		water = 0.0
		_show()
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(_jug, ^"transform", Transform3D(Basis(Vector3.BACK, -1.25), Vector3(-0.16, 1.1, 0.02)), 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_stream.show()
		sound("hotel_pour", BASIN, -9.0))
	var from := water
	tween.tween_method(func(t: float) -> void:
		water = lerpf(from, minf(from + 0.5, 1.0), t)
		_show(), 0.0, 1.0, 1.3)
	tween.tween_callback(_stream.hide)
	tween.tween_property(_jug, ^"transform", Transform3D(Basis.IDENTITY, Vector3(-0.17, 0.79, -0.08)), 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_busy = false
		sound("clink", Vector3(-0.17, 0.8, 0), -20.0, 0.7))


func _splash() -> void:
	sound("hotel_splash", BASIN, -14.0, 1.2)
	Captions.say(self, ["Cold. Carbolic and roses.", "Clean. Dr. Hale made everybody do this, and was laughed at, and lost fewer patients.", "The towel is dry, and warm."][randi() % 3])
	create_tween().tween_method(func(t: float) -> void: _surface.position.y = _level() + 0.004 * sin(t * 20.0) * (1.0 - t), 0.0, 1.0, 1.4)


func _level() -> float:
	return BASIN.y + 0.022 + 0.08 * water


func _show() -> void:
	_surface.visible = water > 0.01
	_surface.position.y = _level()
	var wide := lerpf(0.72, 1.06, water)
	_surface.scale = Vector3(wide, 1, wide)
	_pour.prompt = "Empty the basin" if water >= 0.99 else "Pour some water"
	_wash.prompt = "Wash your hands"
	_wash.collision_layer = Interactable.LAYER if water > 0.01 else 0


func capture() -> Variant:
	return water


func restore(state: Variant) -> void:
	water = clampf(float(state), 0.0, 1.0)
	_show()
