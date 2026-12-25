class_name P86Scene
extends Prop
## The two places of the seventh terrace, and the hour. The terrace lies in the night, and
## only the fire lights it. The stair out of the fire comes up in the garden, and there the
## sun rises. Each is hidden while the player is in the other.
##
## `hour` runs from 0, the night, to 1, the morning. Others ask for it, and add what belongs to
## only one place to `night` or `day`.

## The hour changed.
signal hour_changed(hour: float)
## The player went from one place to the other.
signal went(to_garden: bool)

const DATA := "res://data/finale/p86.json"
const CARVED := "res://art/models/finale_rock/%s.glb"
const TOP := 12.0 ## Height of the garden. This and what follows is as in tools/finale/land/p86.py.
const MOUND := 0.9 ## How far the steps rise to the arch.
const MIDDLE := Vector2(0.0, -100.0) ## Of the arc of the terrace.
const TURN := 120.0
const SUN := Vector3(0.952, 0.245, 0.18)
const FLAME := Vector3(-4.0, 4.6, 19.2)
const GLOW := Vector3(64.0, 16.5, 3.0)
const RISES := 21.0 ## Seconds that the sunrise takes.
const FIRELIGHT := Color("#ff7a2c")
const FIRE_ENERGY := 4.2
const MOON := [0.947, 0.292, -0.133] ## Over the way on, as it is seen from the path.
## The sky at four moments, and the hour of each. All name the same values.
const SKIES := {
	0.0: {"high": "#070c26", "middle": "#101a42", "low": "#2a3560", "band": "#4a4f80", "band_bright": 0.10, "band_high": 0.12, "bright": 1.0, "sun_way": [0.93, -0.22, 0.176], "sun_color": "#ff8a50", "sun_bright": 0.0,
		"moon_way": MOON, "moon_color": "#d5dcf0", "moon_bright": 0.55, "moon_size": 0.05, "stars": 1.9, "cirrus": 0.16, "heaps": 0.30, "heaps_high": 0.07, "cloud_light": "#4a5480", "cloud_shade": "#161e42", "water": "#0a1434"},
	0.42: {"high": "#1b2a66", "middle": "#5a5f9e", "low": "#c98a9a", "band": "#ff6a4e", "band_bright": 0.75, "band_high": 0.09, "bright": 0.85, "sun_way": [0.965, -0.03, 0.182], "sun_color": "#ff9a5c", "sun_bright": 0.0,
		"moon_way": MOON, "moon_color": "#f4e4e0", "moon_bright": 0.8, "moon_size": 0.05, "stars": 0.5, "cirrus": 0.48, "heaps": 0.92, "heaps_high": 0.11, "cloud_light": "#ff8a7c", "cloud_shade": "#4c4678", "water": "#1a2450"},
	0.7: {"high": "#244a98", "middle": "#6a86ba", "low": "#d8957a", "band": "#ff8440", "band_bright": 0.70, "band_high": 0.10, "bright": 0.8, "sun_way": [0.963, 0.075, 0.182], "sun_color": "#ffb878", "sun_bright": 0.8,
		"moon_way": MOON, "moon_color": "#fff0e0", "moon_bright": 0.8, "moon_size": 0.05, "stars": 0.0, "cirrus": 0.46, "heaps": 0.95, "heaps_high": 0.12, "cloud_light": "#ffb084", "cloud_shade": "#8a7a9c", "water": "#18406a"},
	1.0: {"high": "#1f529c", "middle": "#5c8cc2", "low": "#c7a08a", "band": "#ff9c5a", "band_bright": 0.42, "band_high": 0.10, "bright": 0.76, "sun_way": [0.952, 0.245, 0.18], "sun_color": "#ffe0b0", "sun_bright": 0.55,
		"moon_way": MOON, "moon_color": "#fff6ea", "moon_bright": 0.95, "moon_size": 0.05, "stars": 0.0, "cirrus": 0.44, "heaps": 0.95, "heaps_high": 0.14, "cloud_light": "#ecd0ba", "cloud_shade": "#86a0c8", "water": "#0c3c62"},
}

var hour := 0.0:
	set(value):
		hour = value
		_color_the_air()
		hour_changed.emit(value)
var in_garden := false
var crags: Array[MeshInstance3D] = [] ## The needles of rock before the rim.
var night: Node3D ## What is only seen from the terrace.
var day: Node3D ## And only from the garden.
var fire := 1.0 ## How bright the wall of fire is now.

var _ground: FinaleGround
var _heavens: PurgatorioHeavens
var _rising: Tween
var _time := 0.0
var _both := false


static func of(node: Node) -> P86Scene:
	return node.get_tree().get_first_node_in_group(&"p86_scene") as P86Scene


static func data() -> Dictionary:
	return Building.read_json(DATA)


## Where the middle of the terrace is at an x.
static func arc(x: float) -> float:
	return MIDDLE.y + sqrt(TURN * TURN - x * x)


## The meshes of something carved, under a node.
static func carved(model: String, material: Material, under: Node3D) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	var land := (load(CARVED % model) as PackedScene).instantiate()
	for piece: Node in land.find_children("part_*", "MeshInstance3D", true, false):
		var copy := MeshInstance3D.new()
		copy.mesh = (piece as MeshInstance3D).mesh
		copy.material_override = material
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		under.add_child(copy)
		result.append(copy)
	land.free()
	return result


func _ready() -> void:
	add_to_group(&"p86_scene")
	_ground = FinaleGround.of(self)
	_heavens = PurgatorioHeavens.of(self)
	night = pivot(Vector3.ZERO)
	day = pivot(Vector3.ZERO)
	var marble := _ground.material_of("p86_terrace")
	carved("p86_skirt_night", marble, night)
	carved("p86_skirt_day", marble, day)
	crags = carved("p86_crags", null, day)
	_ground.air.tonemap_mode = Environment.TONE_MAPPER_ACES # It keeps flames golden, where the other makes them pale.
	hour = 0.0
	_look_from(Vector3.ZERO)


func eye() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return to_local(camera.global_position) if camera != null else Vector3.ZERO


func _process(delta: float) -> void:
	_time += delta
	var at := eye()
	_look_from(at)
	# The fire is never still, and up in the garden the seven flames shine instead.
	if at.x < 24.0:
		var flicker := 1.0 + 0.10 * sin(_time * 7.3) + 0.08 * sin(_time * 12.1 + 1.0) + 0.07 * sin(_time * 3.1) + 0.05 * sin(_time * 23.0)
		fire = flicker * smoothstep(24.0, 14.0, at.x) * lerpf(1.0, 0.45, hour)
		_ground.move("key_a", FLAME + Vector3(0, 0.3 * sin(_time * 5.0), 0.5 * sin(_time * 3.7)), 48.0)
		_ground.shine("key_a", FIRELIGHT, FIRE_ENERGY * fire * lerpf(1.0, 0.62, smoothstep(16.0, 6.5, absf(at.x))))
		# The path gives the light of the fire back from below, and the sea does from far down.
		_ground.shine("below", Color("#23243a").lerp(Color("#6e4630"), smoothstep(26.0, 7.0, absf(at.x)) * (1.0 - hour)), lerpf(0.34, 0.5, smoothstep(26.0, 7.0, absf(at.x))))
		if hour < 0.5: # By day the road on the water is the sun's own.
			var toward := Vector3(clampf(-at.x, -30.0, 30.0) * 0.045, 0.0, 1.0).normalized()
			_heavens.sea.set_shader_parameter(&"sun_way", Vector3(toward.x, 0.02, toward.z))
			_heavens.sea.set_shader_parameter(&"sun_color", FIRELIGHT)
			_heavens.sea.set_shader_parameter(&"steep", 2.4) # So that it reaches far toward whoever looks.
			_heavens.sea.set_shader_parameter(&"moon_bright", 0.0)
			_heavens.sea.set_shader_parameter(&"sun_bright", 0.9 * fire * smoothstep(40.0, 10.0, absf(at.x)))
	else:
		_ground.move("key_a", GLOW, 34.0)
		_ground.shine("key_a", Color("#ffc98a"), lerpf(2.6, 0.7, hour) * smoothstep(26.0, 33.0, at.x) * (1.0 + 0.04 * sin(_time * 6.0)))
	if hour < 1.0 and _rising == null:
		if _was_here_before and at.x > 10.0: # Whoever comes back finds the night on the terrace, and up here the day.
			_rising = create_tween()
			_rising.tween_interval(0.1)
			hour = 1.0
		elif at.y > TOP - 1.5 and at.x > 30.0:
			rise(RISES)


var _was_here_before := Finale.act_is_done(86)


## The sun comes up.
func rise(seconds: float) -> void:
	sound("p86_sunrise", Vector3(80, 20, 0), 6.0)
	_rising = create_tween()
	_rising.tween_property(self, ^"hour", 1.0, seconds).set_trans(Tween.TRANS_SINE)


func _look_from(at: Vector3) -> void:
	night.visible = at.x < 27.0 and at.y < 10.5
	day.visible = at.x > 13.5
	var above := at.x > 26.0
	if above != in_garden:
		in_garden = above
		_color_the_air()
		went.emit(above)


func _color_the_air() -> void:
	if _heavens == null:
		return
	var from := 0.0
	for next: float in SKIES:
		if next >= hour and next > 0.0:
			_heavens.blend(SKIES[from], SKIES[next], (hour - from) / (next - from))
			break
		from = next
	_heavens.sea.set_shader_parameter(&"moon_bright", 0.12) # One road on the water is enough.
	_heavens.sea.set_shader_parameter(&"steep", 1.3)
	_heavens.sea.set_shader_parameter(&"haze", 0.00009)
	var dawn := smoothstep(0.0, 0.45, hour)
	var gold := smoothstep(0.35, 1.0, hour)
	# White marble shows the color of its shade, so what falls from the sky is nearly gray.
	var above := (Color("#7d8499") if not in_garden else Color("#76839f")).lerp(Color("#b3a6b4"), dawn).lerp(Color("#b2bccb"), gold)
	var below := Color("#23243a").lerp(Color("#7a5f62"), dawn).lerp(Color("#706a4c"), gold)
	_ground.shine("above", above, lerpf(0.42 if not in_garden else 0.62, 0.62, dawn) + 0.08 * gold)
	_ground.shine("below", below, lerpf(0.34, 0.42, dawn))
	_ground.shine("key_b", Color("#ff6a4a").lerp(Color("#ffb873"), gold), 2.9 * smoothstep(0.18, 1.0, hour))
	var air := _ground.air
	air.background_color = Color("#101a42").lerp(Color("#8a6a86"), dawn).lerp(Color("#a9bcd4"), gold)
	air.ambient_light_color = above
	air.ambient_light_energy = lerpf(0.4, 0.25, dawn)
	air.glow_intensity = lerpf(0.8, 0.38, gold)
	# Before the sun the forest stands in mist, and each row of trees is paler than the one before it.
	air.fog_density = lerpf(0.004, 0.017 if in_garden else 0.004, 1.0 - gold)
	air.fog_light_color = (Color("#1b2548") if not in_garden else Color("#3c4d78")).lerp(Color("#b08496"), dawn).lerp(Color("#e6d2bc"), gold)
