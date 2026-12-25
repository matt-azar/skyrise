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
const MIDDLE := Vector2(0.0, -100.0) ## Of the arc of the terrace.
const TURN := 120.0
const SUN := Vector3(0.952, 0.245, 0.18)
const FLAME := Vector3(-4.0, 4.6, 19.2)
const GLOW := Vector3(64.0, 16.5, 3.0)
const RISES := 21.0 ## Seconds that the sunrise takes.
const FIRELIGHT := Color("#ff7a2c")
const FIRE_ENERGY := 4.2

var hour := 0.0:
	set(value):
		hour = value
		_color_the_air()
		hour_changed.emit(value)
var in_garden := false
var night: Node3D ## What is only seen from the terrace.
var day: Node3D ## And only from the garden.
var fire := 1.0 ## How bright the wall of fire is now.

var _ground: FinaleGround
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
	night = pivot(Vector3.ZERO)
	day = pivot(Vector3.ZERO)
	var marble := _ground.material_of("p86_terrace")
	carved("p86_skirt_night", marble, night)
	carved("p86_skirt_day", marble, day)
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
		went.emit(above)


func _color_the_air() -> void:
	var dawn := smoothstep(0.0, 0.45, hour)
	var gold := smoothstep(0.35, 1.0, hour)
	var above := Color("#5c6a8e").lerp(Color("#a98fb8"), dawn).lerp(Color("#7fa4d8"), gold)
	var below := Color("#1c1f38").lerp(Color("#7a5566"), dawn).lerp(Color("#6a6a3c"), gold)
	_ground.shine("above", above, lerpf(0.55, 0.62, dawn) + 0.10 * gold)
	_ground.shine("below", below, lerpf(0.30, 0.42, dawn))
	_ground.shine("key_b", Color("#ff6a4a").lerp(Color("#ffb873"), gold), 2.9 * smoothstep(0.18, 1.0, hour))
	var air := _ground.air
	air.background_color = Color("#0a1024").lerp(Color("#8a6a86"), dawn).lerp(Color("#e8c79a"), gold)
	air.ambient_light_color = above
	air.ambient_light_energy = lerpf(0.4, 0.25, dawn)
	air.glow_intensity = lerpf(0.8, 0.38, gold)
	air.fog_light_color = Color("#141c38").lerp(Color("#a87a8c"), dawn).lerp(Color("#f2cf9c"), gold)
