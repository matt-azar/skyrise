extends CasinoVowsProp
## The conversation pit, and the fire that hangs in the middle of it.

const LIGHT := 2.0

var is_lit := false

var _flames: Array[ShaderMaterial] = []
var _cards: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _handle: Interactable
var _strength := 0.0
var _tween: Tween
var _time := 0.0


func _ready() -> void:
	remember()
	join_remote(&"fire")
	for i: int in 19: # The ring of seats and its back, open to the north.
		var turn := deg_to_rad(-62.0 + 304.0 * (i + 0.5) / 19.0)
		var way := Vector3(cos(turn), 0, sin(turn))
		solid(Vector3(0.5, 0.47, 0.64), way * 1.7 + Vector3(0, 0.235, 0), -turn)
		solid(Vector3(0.42, 0.81, 0.72), way * 2.15 + Vector3(0, 0.405, 0), -turn)
	solid(Vector3(0.8, 1.2, 0.8), Vector3(0, 0.6, 0))
	var still := pivot(Vector3.ZERO)
	lathe([Vector2(0.26, 0), Vector2(0.24, 0.03), Vector2(0.07, 0.08), Vector2(0.06, 0.24), Vector2(0.2, 0.28), Vector2(0.46, 0.36), Vector2(0.47, 0.38), Vector2(0.44, 0.38), Vector2(0.2, 0.32), Vector2(0, 0.31)], Vector3.ZERO, "#c8452f r0.28", still)
	lathe([Vector2(0.5, 1.12), Vector2(0.51, 1.14), Vector2(0.17, 1.86), Vector2(0.11, 1.95), Vector2(0.11, 3.75)], Vector3.ZERO, "#c8452f r0.28", still)
	part(folded([Vector2(0.49, 1.13), Vector2(0.15, 1.85)], Vector2.ONE, 6, 0.0, cloth("#1a1412 r0.9")), Vector3.ZERO, still)
	for at: Array in [[0.512, 1.14], [0.475, 0.38], [0.118, 2.05]]:
		tube(_circle(at[0], at[1]), 0.009, BRASS, still)
	for i: int in 3:
		var turn := TAU * i / 3.0 + 0.5
		tube([Vector3(cos(turn) * 0.455, 0.37, sin(turn) * 0.455), Vector3(cos(turn) * 0.49, 1.14, sin(turn) * 0.49)], 0.008, BRASS, still)
		var log_ := cylinder(0.05, 0.46, Vector3(cos(turn) * 0.05, 0.385 + i * 0.035, sin(turn) * 0.05), "#3a271c r0.95", still)
		log_.rotation = Vector3(PI / 2.0, turn, 0)
	merge_parts(still)
	var shader := load("res://game/props/penthouse/salon_flame.gdshader") as Shader
	for i: int in 3:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.62, 0.62)
		var fire := ShaderMaterial.new()
		fire.shader = shader
		fire.set_shader_parameter(&"seed", 1.7 + i * 2.3)
		fire.set_shader_parameter(&"tongues", 4.0 + i)
		quad.material = fire
		_flames.append(fire)
		var card := part(quad, Vector3(0, 0.7, 0))
		card.rotation.y = i * PI / 3.0
		_cards.append(card)
	_light = lamp(Vector3(0, 0.85, 0), Color("ff9a4a"), LIGHT, 5.5)
	_crackle = loop("loop_penthouse_fire", Vector3(0, 0.6, 0), 0.0, 11.0)
	_handle = handle("", Vector3(0.9, 0.9, 0.9), Vector3(0, 0.8, 0), func(_player: Player) -> void: work())
	_show()


func _circle(radius: float, y: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in 33:
		path.append(Vector3(cos(TAU * i / 32.0) * radius, y, sin(TAU * i / 32.0) * radius))
	return path


func capture() -> Variant:
	return is_lit


func restore(state: Variant) -> void:
	is_lit = bool(state)
	_show()


func work() -> void:
	is_lit = not is_lit
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if is_lit:
		sound("penthouse_fire_light", Vector3(0, 0.5, 0), -4.0)
		_crackle.play()
	else:
		_crackle.stop()
	_tween.tween_method(_burn, _strength, 1.0 if is_lit else 0.0, 0.9)
	_tell()


func is_working() -> bool:
	return is_lit


func _tell() -> void:
	_handle.prompt = "Put out the fire" if is_lit else "Light the fire"
	tell_panel()


func _show() -> void:
	_tell()
	_burn(1.0 if is_lit else 0.0)
	if is_lit:
		FloorManager.when_complete(_crackle.play)
	else:
		_crackle.stop()


func _burn(strength: float) -> void:
	_strength = strength
	for i: int in _flames.size():
		_flames[i].set_shader_parameter(&"strength", strength)
		_cards[i].visible = strength > 0.01
	_light.visible = strength > 0.01
	set_process(strength > 0.01)


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = LIGHT * _strength * (1.0 + 0.09 * sin(_time * 7.3) + 0.07 * sin(_time * 11.9 + 1.0))
