class_name P81Voices
extends Prop
## Voices that fly along the terrace, seen as streaks of light. With the eyes shut, what they say stands in the air
## where they went by. And Aglaurus, who became a stone: only shut eyes see her in it.

const STREAK := preload("res://game/props/finale/purgatorio/p81_streak.gdshader")
const INNER := preload("res://game/props/finale/purgatorio/p81_inner.gdshader")
const EVERY := 13.0 ## Seconds between two of them.
const SPEED := 17.0
const LONG := 14.0
const STAYS := 7.0
## What is said, word for word from cantos 13 and 14.
const WORDS: Array[String] = ["Vinum non habent", "I am Orestes!", "Love those from whom ye have had evil!", "Shall slay me whosoever findeth me!", "I am Aglaurus, who became a stone!"]
const BEFORE := 3 # So many of them are heard before the break. The others are beyond.
const STONE_AT := Vector3(2.65, 0.02, -40.0)

@export var aglaurus_turn := 250.0

var _streak: MeshInstance3D
var _she: MeshInstance3D
var _light := ShaderMaterial.new()
var _inner := ShaderMaterial.new()
var _label: Label3D
var _time := EVERY - 5.0
var _next := 0
var _path: Array[Vector3] = []
var _went := 0.0
var _age := 99.0
var _flying := false


func _ready() -> void:
	add_to_group(&"p81_voices")
	_light.shader = STREAK
	_streak = part(_ribbon(), Vector3.ZERO)
	_streak.material_override = _light
	_streak.custom_aabb = AABB(Vector3(-3, -3, -LONG), Vector3(6, 6, LONG * 2.0))
	_streak.visible = false
	_label = words("", 0.34, Vector3.ZERO, Color(1.0, 0.86, 0.6, 0.0), "garamond_italic")
	_label.no_depth_test = true
	_label.fixed_size = false
	_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_label.render_priority = P81Eyes.THROUGH + 4
	_label.shaded = false
	_inner.shader = INNER
	_inner.render_priority = P81Eyes.THROUGH
	var she := FinaleFigures.one("p81_aglaurus", _inner)
	she.position = STONE_AT
	she.rotation.y = deg_to_rad(aglaurus_turn)
	she.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(she)
	_she = she


func _process(delta: float) -> void:
	var eyes := P81Eyes.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if eyes == null or player == null:
		return
	if _light.render_priority != P81Eyes.THROUGH + 3:
		eyes.show_through(_light, 3)
		eyes.show_through(_inner)
	_she.visible = eyes.amount > 0.0
	_time += delta
	_age += delta
	if _flying:
		_fly(delta)
	elif _time > EVERY:
		_start(to_local(player.global_position))
	_label.modulate.a = eyes.amount * eyes.amount * smoothstep(0.0, 0.8, _age) * (1.0 - smoothstep(STAYS - 2.0, STAYS, _age))


## The voice that is in the air or was last, for tests.
func last_words() -> String:
	return _label.text


## For pictures: one hangs in the air where it is after a share of its way. Below 0 they fly again.
func hold(at: Array, went: float, said: float) -> void:
	set_process(went < 0.0)
	_flying = false
	_streak.visible = false
	if went >= 0.0:
		_start(Vector3(at[0], at[1], at[2]))
		_went = went
		_fly(0.0)
		_label.modulate.a = said


## Against the player's way, from far ahead to far behind.
func _start(at: Vector3) -> void:
	_time = 0.0
	_flying = true
	_went = 0.0
	var beyond := at.z < -31.0
	_label.text = WORDS[BEFORE + _next % (WORDS.size() - BEFORE) if beyond else _next % BEFORE]
	_next += 1
	_path = [at + Vector3(9, 7, -58), at + Vector3(4.5, 3.6, -22), at + Vector3(2.2, 2.5, -7), at + Vector3(1.6, 2.4, 3), at + Vector3(4.5, 3.6, 22), at + Vector3(9, 8, 55)]
	_label.position = at + Vector3(1.4, 1.9, -5.0)
	_age = -58.0 / SPEED * 0.85
	sound("finale_p81_voice", at + Vector3(2, 2.4, -3), -8.0, randf_range(0.94, 1.05))


func _fly(delta: float) -> void:
	_went += delta * SPEED / 113.0
	if _went >= 1.0:
		_flying = false
		_streak.visible = false
		return
	var here := _on_path(_went)
	_streak.visible = true
	_streak.position = here
	var ahead := _on_path(minf(_went + 0.02, 1.0)) - here
	if ahead.length() > 0.01:
		_streak.basis = Basis.looking_at(-ahead.normalized())
	_light.set_shader_parameter(&"strength", sin(_went * PI) * 1.4)


func _on_path(t: float) -> Vector3:
	var x := t * (_path.size() - 1)
	var i := mini(int(x), _path.size() - 2)
	return _path[i].cubic_interpolate(_path[i + 1], _path[maxi(i - 1, 0)], _path[mini(i + 2, _path.size() - 1)], x - i)


func _ribbon() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 24:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
			var t := (i + corner.x) / 24.0
			tool.set_uv(Vector2(t, corner.y))
			tool.set_uv2(Vector2.ZERO)
			tool.add_vertex(Vector3(0, 0, (t - 1.0) * LONG))
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)] as Array[Vector2]:
		tool.set_uv(corner)
		tool.set_uv2(Vector2(1, 0))
		tool.add_vertex(Vector3.ZERO)
	return tool.commit()
