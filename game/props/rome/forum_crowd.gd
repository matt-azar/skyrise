class_name RomeForumCrowd
extends Prop
## The throng of citizens in the Forum: shadows on the paving with nobody to cast them,
## a murmur, and voices from here and there. The orator on the rostra moves them, and
## at the worst (or the best) they fetch fire and carry it out of both gates.
##
## Its origin is the floor's own, so places here are the plan's.

const GROUP := &"rome_forum_crowd"
const PEOPLE := 74
const LIGHT := Vector2(0, 11.3) # Where the light behind them stands, between the braziers.
const TORCHES := 16
const SPOTS: Array[Vector3] = [Vector3(-3.6, 1.6, 7.4), Vector3(3.3, 1.6, 5.4), Vector3(0.9, 1.6, 5.0), Vector3(-1.6, 1.6, 5.6)]
const CLEAR: Array[Rect2] = [Rect2(-2.3, 6.9, 4.6, 3.2), Rect2(-3.9, 8.1, 2.0, 1.1), Rect2(1.9, 8.0, 1.8, 1.0), Rect2(4.4, 5.3, 2.0, 2.6), Rect2(-5.0, 4.8, 1.4, 1.4)]

## How loud they are, from 0 to 1.
var noise := 0.0
## How far the orator has moved them, from 0 to 1.
var heat := 0.0
var is_here := false

var _shadows: MultiMeshInstance3D
var _ink: ShaderMaterial
var _murmur: AudioStreamPlayer3D
var _uproar: AudioStreamPlayer3D
var _voices: Array[Voice] = []
var _next := 0
var _strength := 0.0
var _unrest := 0.0
var _clock := 0.0
var _torches: Array[Node3D] = []
var _paths: Array[Vector4] = [] # Where each torch starts, on which side it goes out, and when.
var _march := -1.0
var _glow: OmniLight3D


static func near(node: Node) -> RomeForumCrowd:
	return node.get_tree().get_first_node_in_group(GROUP) as RomeForumCrowd


func _ready() -> void:
	add_to_group(GROUP)
	_ink = ShaderMaterial.new()
	_ink.shader = load("res://game/props/rome/forum_shadow.gdshader") as Shader
	var card := PlaneMesh.new()
	card.size = Vector2(1.5, 2.3)
	card.center_offset = Vector3(0, 0, -1.15)
	card.material = _ink
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = card
	var places := _places()
	many.instance_count = places.size()
	for i: int in places.size():
		var at := places[i]
		var away := (at - LIGHT).normalized()
		var turn := Basis(Vector3.UP, atan2(-away.x, -away.y))
		many.set_instance_transform(i, Transform3D(turn, Vector3(at.x, 0.012 + i * 0.00006, at.y)))
		many.set_instance_custom_data(i, Color(fposmod(i * 0.618034, 1.0), 0, 0))
	_shadows = MultiMeshInstance3D.new()
	_shadows.name = "Shadows"
	_shadows.multimesh = many
	_shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadows.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_shadows.visible = false
	add_child(_shadows)
	_murmur = loop("loop_rome_forum_murmur", Vector3(0, 1.6, 6.5), -60.0, 30.0)
	_uproar = loop("loop_rome_forum_uproar", Vector3(0, 1.6, 6.5), -60.0, 34.0)
	for spot: Vector3 in SPOTS:
		var voice := Voice.add_to(self, spot, 1.0)
		voice.earshot = 16.0
		_voices.append(voice)
	set_process(false)


## The crowd gathers, or goes.
func gather(now: bool) -> void:
	is_here = now
	if now:
		_shadows.visible = true
		_murmur.play()
		_uproar.play()
		set_process(true)


## Somebody calls out, or with `all`, half the square does. Returns how long it takes.
func shout(id: String, all := false) -> float:
	_next = (_next + 1) % SPOTS.size()
	var voice := _voices[_next]
	voice.pitch_scale = 1.0
	voice.speak("rome_forum_crowd/" + id)
	if all:
		for i: int in range(1, SPOTS.size()):
			var other := _voices[(_next + i) % SPOTS.size()]
			other.earshot = 0.0
			other.pitch_scale = [1.0, 0.88, 1.13, 0.95][i]
			_later(other, id, i * 0.09)
	return voice.stream.get_length() if voice.stream != null else 2.0


func hush() -> void:
	for voice: Voice in _voices:
		voice.stop()
		voice.line = ""


## They fetch fire, and carry it out into the streets on both sides.
func riot() -> void:
	if _march >= 0.0:
		return
	_march = 0.0
	sound("rome_forum_flare", Vector3(0, 1.0, 7.5), 2.0)
	for i: int in TORCHES:
		var torch := pivot(Vector3.ZERO)
		RomeFlame.add(torch, Vector3.ZERO, 0.42)
		_torches.append(torch)
		var side := -1.0 if i % 2 == 0 else 1.0
		_paths.append(Vector4(side * randf_range(0.4, 3.4), randf_range(4.7, 6.6), side, i * 0.32 + randf() * 0.3))
		torch.visible = false
	_glow = lamp(Vector3(0, 2.2, 6.0), Color("ff8a3c"), 0.0, 9.0)


func is_marching() -> bool:
	return _march >= 0.0


func _places() -> Array[Vector2]:
	var dice := RandomNumberGenerator.new()
	dice.seed = 44
	var found: Array[Vector2] = []
	for i: int in 4000:
		if found.size() >= PEOPLE:
			break
		var at := Vector2(dice.randf_range(-5.6, 5.6), dice.randf_range(4.2, 10.4))
		if CLEAR.any(func(area: Rect2) -> bool: return area.has_point(at)) or found.any(func(other: Vector2) -> bool: return other.distance_to(at) < 0.5):
			continue
		found.append(at)
	return found


func _later(voice: Voice, id: String, wait: float) -> void:
	await get_tree().create_timer(wait, false).timeout
	if is_instance_valid(voice) and voice.is_inside_tree():
		voice.speak("rome_forum_crowd/" + id)
		voice.earshot = 16.0


func _process(delta: float) -> void:
	_strength = move_toward(_strength, 0.82 if is_here else 0.0, delta * (0.5 if is_here else 0.25))
	_unrest = lerpf(_unrest, clampf(noise, 0.0, 1.0), 1.0 - exp(-3.0 * delta))
	_ink.set_shader_parameter(&"strength", _strength)
	_clock += delta * lerpf(0.5, 3.8, _unrest)
	_ink.set_shader_parameter(&"clock", _clock)
	_ink.set_shader_parameter(&"unrest", _unrest)
	_ink.set_shader_parameter(&"raised", clampf(_unrest * heat * 1.6 - 0.25, 0.0, 1.0) if _march < 0.0 else 1.0)
	_ink.set_shader_parameter(&"walking", 1.0 if _march >= 0.0 else 0.0)
	var there := _strength / 0.82
	_murmur.volume_db = linear_to_db(maxf(there * lerpf(0.05, 0.6, _unrest), 0.0005))
	_uproar.volume_db = linear_to_db(maxf(there * maxf(_unrest - 0.45, 0.0) * (0.5 + heat), 0.0005))
	if _march >= 0.0:
		_carry(delta)
	if not is_here and _strength <= 0.0 and _march < 0.0:
		_shadows.visible = false
		_murmur.stop()
		_uproar.stop()
		set_process(false)


func _carry(delta: float) -> void:
	_march += delta
	var middle := 0.0
	for i: int in _torches.size():
		var path := _paths[i]
		var torch := _torches[i]
		var own := _march - path.w - 0.6
		if own < 0.0:
			continue
		if not torch.visible:
			torch.visible = true
			sound("rome_light", Vector3(path.x, 2.0, path.y), -10.0, randf_range(0.8, 1.2))
		# Up, a moment's waving, along to the colonnade, and out by the gate at z = 3.
		var walk := maxf(own - 3.2, 0.0) * 2.1
		var turn := Vector2(path.x + path.z * 0.4, 3.1 + (i % 3) * 0.25)
		var first := Vector2(path.x, path.y).distance_to(turn)
		var at := Vector2(path.x, path.y).move_toward(turn, minf(walk, first)) + Vector2(path.z * maxf(walk - first, 0.0), 0)
		var bob := sin(own * 5.5 + i) * 0.05 + (sin(own * 3.0 + i * 2.0) * 0.12 if walk <= 0.0 else 0.0)
		torch.position = Vector3(at.x, 2.05 + bob + minf(own, 0.6) * 0.2, at.y)
		torch.scale = Vector3.ONE * minf(own * 2.0, 1.0)
		torch.visible = absf(at.x) < 8.0
		middle += 1.0 if torch.visible else 0.0
	_glow.light_energy = move_toward(_glow.light_energy, middle / TORCHES * 2.4, delta * 1.6)
	if _march > 6.0 and middle <= 0.0:
		_march = -1.0
		for torch: Node3D in _torches:
			torch.queue_free()
		_torches.clear()
		_paths.clear()
		_glow.queue_free()
