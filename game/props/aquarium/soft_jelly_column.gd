class_name JellyColumn
extends Prop
## A round tank of jellies that sings one note while it is touched on.
## The columns' notes make a scale in which any of them sound well together.

const GROUP := &"jelly_columns"
const KINDS: Array[String] = ["moon_jelly", "sea_nettle", "comb_jelly"]
const NAMES: Array[String] = ["Moon jelly", "Sea nettle", "Comb jelly"]
const HOW_MANY: Array[int] = [6, 3, 8]
const SIZES: Array[Vector2] = [Vector2(0.13, 0.225), Vector2(0.13, 0.175), Vector2(0.075, 0.125)]
## How far each hangs below its bell, in bell widths.
const TRAILS: Array[float] = [1.5, 5.0, 0.6]
const WATER: Array[Color] = [Color(0.012, 0.11, 0.42), Color(0.008, 0.07, 0.34), Color(0.006, 0.03, 0.15)]
## A3 B3 D4 E4 F#4 A4 B4, as ratios of the recording's D4.
const RATIOS: Array[float] = [0.74915, 0.84090, 1.0, 1.12246, 1.25992, 1.49831, 1.68179]
const COLORS: Array[Color] = [
	Color(0.45, 0.2, 1.0), Color(0.2, 0.3, 1.0), Color(0.1, 0.65, 1.0), Color(0.1, 1.0, 0.72),
	Color(0.95, 0.85, 0.3), Color(1.0, 0.48, 0.25), Color(1.0, 0.3, 0.6),
]
const LOW := 0.6
const HIGH := 2.95
const RADIUS := 0.55
const FAR := 17.0
## Beats each second, alone and when singing.
const BEAT := 0.42
const SONG_BEAT := 0.5
const JELLY := preload("res://game/props/aquarium/soft_jelly.gdshader")
const COLUMN := preload("res://game/props/aquarium/soft_column.gdshader")
const CLEAR := preload("res://game/props/aquarium/soft_glass.gdshader")

static var _meshes: Dictionary[int, ArrayMesh] = {}

@export var jelly := "moon_jelly"
## 0 to 6, low to high.
@export var note := 2

## True while touched on, until touched again.
var ringing := false
## 0 to 1. How loudly it sings now.
var level := 0.0
var species: String:
	get:
		return jelly
var tank: Tank:
	get:
		return JellyTank.current(self)

var _kind := 0
var _until := 0.0 # For notes that end by themselves.
var _clock := 0.0
var _strike := -9.0
var _rise := 0.35
var _bodies: Array[Drifter] = []
var _many: MultiMesh
var _water: ShaderMaterial
var _flesh: ShaderMaterial
var _clear: ShaderMaterial
var _pearl: StandardMaterial3D
var _light: OmniLight3D
var _voice: AudioStreamPlayer3D
var _touch: Interactable
var _seen := false


class Drifter extends RefCounted:
	var at: Vector3
	var up := Vector3.UP
	var speed := Vector3.ZERO
	var lean := Vector3.ZERO
	var goal: Vector3
	var size := 0.15
	var beat := 0.0
	var pace := 1.0
	var seed := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(&"sea_life")
	remember()
	_kind = maxi(KINDS.find(jelly), 0)
	note = clampi(note, 0, RATIOS.size() - 1)
	_build()
	var dice := RandomNumberGenerator.new()
	dice.seed = 100 + note * 7
	for i: int in HOW_MANY[_kind]:
		var made := Drifter.new()
		made.size = lerpf(SIZES[_kind].x, SIZES[_kind].y, dice.randf())
		made.seed = dice.randf()
		made.beat = dice.randf()
		made.pace = dice.randf_range(0.8, 1.2) * 0.17 / made.size
		made.at = _somewhere(made, dice)
		made.goal = _somewhere(made, dice)
		_bodies.append(made)
	_swim(0.0)
	_show()


func _process(delta: float) -> void:
	_clock += delta
	if _until > 0.0 and _clock > _until:
		_until = 0.0
	var wanted := 1.0 if ringing or _until > 0.0 else 0.0
	if level != wanted:
		level = move_toward(level, wanted, delta * (_rise if wanted > level else 0.45))
		if level > 0.0 and not _voice.playing:
			_voice.play(randf() * 3.0)
		elif level == 0.0:
			_voice.stop()
		_voice.volume_db = linear_to_db(maxf(level * level * (3.0 - 2.0 * level), 0.0005)) - 9.0
	if not _seen or not _is_near():
		return
	if _strike < HIGH + 1.0:
		_strike += delta * 1.5
	_swim(delta)
	_show()


# --- Singing ---

## Touch once to ring, again to hush.
func touch() -> void:
	ringing = not ringing
	_until = 0.0
	_touch.prompt = "Hush the column" if ringing else "Touch the pearl"
	if ringing:
		_begin_note(0.9)
		fact("jelly_column")


## A note that ends by itself.
func sing(seconds: float, rise := 2.0) -> void:
	_until = _clock + seconds
	_begin_note(rise)


func hush() -> void:
	_until = 0.0
	if ringing:
		touch()


func _begin_note(rise: float) -> void:
	_rise = rise
	_strike = LOW - 0.2
	sound("aquarium_jelly_touch", Vector3(0, 1.2, 0.5), -13.0, RATIOS[note])


## Where the jellies are, in the jellies' tank's space.
func positions() -> PackedVector3Array:
	var result := PackedVector3Array()
	var home := tank
	for body: Drifter in _bodies:
		var at := to_global(body.at)
		result.append(home.to_local(at) if home != null else at)
	return result


func capture() -> Variant:
	return {"ringing": ringing}


func restore(state: Variant) -> void:
	if bool((state as Dictionary).get("ringing", false)) != ringing:
		touch()


# --- Swimming ---

func _is_near() -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_squared_to(global_position + Vector3.UP * 1.7) < FAR * FAR


func _somewhere(body: Drifter, dice: RandomNumberGenerator = null) -> Vector3:
	var turn := (dice.randf() if dice != null else randf()) * TAU
	var out := sqrt(dice.randf() if dice != null else randf()) * (RADIUS - body.size * 1.25)
	var low := LOW + minf(body.size * TRAILS[_kind] * 0.8, 0.8)
	return Vector3(sin(turn) * out, lerpf(low, HIGH - body.size, dice.randf() if dice != null else randf()), cos(turn) * out)


func _swim(delta: float) -> void:
	var together := fposmod(Time.get_ticks_msec() / 1000.0 * SONG_BEAT, 1.0)
	for i: int in _bodies.size():
		var body := _bodies[i]
		body.beat = fposmod(body.beat + delta * lerpf(BEAT * body.pace, SONG_BEAT, level), 1.0)
		if level > 0.0:
			# Falls in with the others.
			var gap := fposmod(together - body.beat + 0.5, 1.0) - 0.5
			body.beat = fposmod(body.beat + gap * level * minf(delta * 1.6, 1.0), 1.0)
		var way := body.goal - body.at
		if way.length() < 0.16:
			body.goal = _somewhere(body)
		# They never swim down: they stop, and sink.
		var wish := (way * Vector3(1, 0, 1)).limit_length(0.4) + Vector3.UP * 0.62
		var before := body.up
		body.up = body.up.lerp(wish.normalized(), minf(delta * 0.35, 1.0)).normalized()
		var push := (0.5 if way.y > 0.0 else 0.09) if body.beat < 0.32 else 0.0
		body.speed += body.up * push * delta * (1.0 if _kind != 2 else 0.6)
		body.speed += Vector3(way.x, 0, way.z) * 0.02 * delta
		body.speed.y -= 0.055 * delta
		body.speed *= exp(-1.3 * delta)
		body.at += body.speed * delta
		for other: Drifter in _bodies:
			var apart := body.at - other.at
			var room := (body.size + other.size) * 1.05
			if other != body and apart.length_squared() < room * room:
				body.at += apart * 0.25 * delta
		var flat := Vector2(body.at.x, body.at.z).limit_length(RADIUS - body.size * 1.12)
		body.at = Vector3(flat.x, clampf(body.at.y, LOW + 0.15, HIGH - body.size * 0.8), flat.y)
		if delta > 0.0:
			body.lean = body.lean.lerp((body.up - before) / delta * 0.9 + body.speed * 1.6, minf(delta * 1.2, 1.0))
		var side := body.up.cross(Vector3(sin(body.seed * TAU), 0, cos(body.seed * TAU))).normalized()
		var facing := Basis(side, body.up, side.cross(body.up))
		var lean := (facing.inverse() * body.lean).clamp(-Vector3.ONE, Vector3.ONE)
		_many.set_instance_transform(i, Transform3D(facing.scaled_local(Vector3.ONE * body.size), body.at))
		_many.set_instance_custom_data(i, Color(body.beat, body.seed, lean.x * 0.5 + 0.5, lean.z * 0.5 + 0.5))


func _show() -> void:
	var home := tank
	var bright := home.brightness if home != null else 1.0
	var glow := home.glow if home != null else 0.0
	var tint: Color = home.light_tint() if home != null else Color.WHITE
	var ripple := global_position.y + _strike
	for material: ShaderMaterial in [_water, _flesh]:
		material.set_shader_parameter(&"sing", level)
		material.set_shader_parameter(&"strike", ripple)
		material.set_shader_parameter(&"bright", bright)
		material.set_shader_parameter(&"glow", glow)
	_water.set_shader_parameter(&"light_color", tint)
	_clear.set_shader_parameter(&"sing", level)
	_light.light_color = (Color(0.16, 0.42, 1.0) * tint).lerp(COLORS[note], level * 0.8)
	_light.light_energy = 1.5 * maxf(bright, 0.08) + 1.3 * level
	_pearl.emission_energy_multiplier = 0.25 + 1.6 * level


# --- Building ---

func _build() -> void:
	_water = _made(COLUMN, {"color": WATER[_kind], "low": LOW, "high": HIGH})
	var wall := CylinderMesh.new()
	wall.top_radius = RADIUS - 0.01
	wall.bottom_radius = RADIUS - 0.01
	wall.height = HIGH - LOW
	wall.radial_segments = 40
	wall.rings = 1
	wall.material = _water
	var inside := _still(wall, Vector3(0, (HIGH + LOW) / 2.0, 0))
	inside.name = "Water"
	_flesh = _made(JELLY, {"kind": _kind})
	if not _meshes.has(_kind):
		_meshes[_kind] = JellyShapes.build(_kind)
	_many = MultiMesh.new()
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_custom_data = true
	_many.mesh = _meshes[_kind]
	_many.instance_count = HOW_MANY[_kind]
	var shoal := MultiMeshInstance3D.new()
	shoal.name = "Jellies"
	shoal.multimesh = _many
	shoal.material_override = _flesh
	shoal.custom_aabb = AABB(Vector3(-0.6, 0.3, -0.6), Vector3(1.2, 3.0, 1.2))
	shoal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shoal)
	_clear = _made(CLEAR, {})
	_clear.render_priority = 1
	var pane := wall.duplicate() as CylinderMesh
	pane.top_radius = RADIUS
	pane.bottom_radius = RADIUS
	pane.cap_top = false
	pane.cap_bottom = false
	pane.material = _clear
	_still(pane, Vector3(0, (HIGH + LOW) / 2.0, 0)).name = "Pane"
	_light = lamp(Vector3(0, 1.7, 0), Color.WHITE, 0.5, 4.4)
	_light.distance_fade_begin = 14.0
	_light.distance_fade_length = 4.0
	_light.light_specular = 0.0
	_voice = loop("loop_aquarium_jelly", Vector3(0, 1.7, 0), -80.0, 24.0)
	_voice.pitch_scale = RATIOS[note]
	_voice.unit_size = 4.5
	# A pearl in a brass plate, leaning back to meet the hand.
	var plate := pivot(Vector3(0, 1.02, 0.8))
	plate.rotation.x = 0.95
	_pearl = StandardMaterial3D.new()
	_pearl.albedo_color = Color(0.93, 0.9, 0.86).lerp(COLORS[note], 0.12)
	_pearl.roughness = 0.18
	_pearl.clearcoat_enabled = true
	_pearl.emission_enabled = true
	_pearl.emission = COLORS[note].lerp(Color.WHITE, 0.25)
	var bead := part(Shapes.sphere(Vector3(0.082, 0.05, 0.082), _pearl, 20), Vector3(0, 0.012, 0), plate)
	bead.name = "Pearl"
	var label := words(NAMES[_kind].to_upper(), 0.024, Vector3(0, 0.0112, 0.08), Color(0.78, 0.76, 0.68), "", plate)
	label.rotation.x = -PI / 2.0
	_touch = handle("Touch the pearl", Vector3(0.34, 0.24, 0.3), Vector3(0, 1.05, 0.8), func(_player: Player) -> void: touch())
	_touch.name = "Touch"
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-0.7, 0, -0.7), Vector3(1.4, 3.5, 1.7))
	seen.screen_entered.connect(func() -> void: _seen = true)
	seen.screen_exited.connect(func() -> void: _seen = false)
	add_child(seen)


func _made(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = shader
	for key: String in values:
		result.set_shader_parameter(key, values[key])
	result.set_shader_parameter(&"middle", global_position)
	result.set_shader_parameter(&"song_color", COLORS[note])
	return result


func _still(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := part(mesh, at)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
