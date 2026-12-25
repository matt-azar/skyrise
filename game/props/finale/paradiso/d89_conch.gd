class_name D89Conch
extends Prop
## A copper sea shell. It keeps the last note that was played, and gives it back to whoever listens.

var _shell: MeshInstance3D
var _paint: ShaderMaterial
var _breath: FinaleSouls
var _last := 4


func _ready() -> void:
	add_to_group(&"d89_listeners")
	var hall := D89Hall.of(self)
	part(D89Hall.mesh("d89_things", "plinth"), Vector3.ZERO).material_override = hall.metal()
	_paint = hall.metal(Color("#e8845c"))
	_shell = part(D89Hall.mesh("d89_things", "conch"), Vector3(0.02, 1.24, 0))
	_shell.scale = Vector3.ONE * 1.15
	_shell.rotation = Vector3(0.0, -0.5, 0.12)
	_shell.material_override = _paint
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, 1.4, 0.6)
	solid.shape = shape
	solid.position.y = 0.7
	add_child(solid)
	var notes: Array = Facts.value(D89Strings.FOUND, [])
	if not notes.is_empty():
		_last = notes[-1]
	_breath = FinaleSouls.one(Vector3(0, 1.3, 0.2), D89Strings.HUES[_last], 0.5)
	_breath.value(&"shown", 0.0)
	_breath.roam(Vector3(0, 2, 0), 3.0)
	add_child(_breath)
	handle("Listen", Vector3(0.9, 0.7, 0.75), Vector3(0, 1.3, 0), func(_player: Player) -> void: _listen())


func heard(string: int) -> void:
	_last = string


func last() -> int:
	return _last


func _listen() -> void:
	var hue := D89Strings.HUES[_last]
	sound("d89_shell_%02d" % _last, Vector3(0, 1.3, 0.1), 2.0)
	_paint.set_shader_parameter(&"lit", hue)
	_breath.tint(0, hue)
	var tween := create_tween()
	tween.tween_method(func(x: float) -> void:
		_paint.set_shader_parameter(&"lit_much", sin(x * PI) * 0.9)
		_breath.put(0, Vector3(0.25 * sin(x * 7.0), 1.3 + 1.6 * x, 0.25 + 0.2 * cos(x * 7.0)))
		_breath.value(&"shown", sin(minf(x * 1.15, 1.0) * PI)), 0.0, 1.0, 3.6)
