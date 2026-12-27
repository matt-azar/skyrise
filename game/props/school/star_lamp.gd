class_name SchoolStarLamp
extends Held
## A coffee can with stars cut in it, a bulb inside and the works of a music box.
## Switched on, it throws colored stars on everything around it and turns, whether it
## is carried or stands somewhere. It works on any floor.
##
## The stars are one shader over the picture, and there is no lamp in the scene. Off, it
## does nothing.

const GROUP := &"school_star_lamps"
const SIZE := Vector3(0.112, 0.156, 0.112)
const LIGHT := Vector3(0, 0.085, 0)
const LOOK := preload("res://game/props/school/stars.gdshader")
const TURN := 0.11 ## Radians a second.
const BEAT := 0.42 ## Seconds to a note.
## The Goodbye Song. 0 holds the note before.
const SONG: Array[int] = [5, 3, 5, 3, 6, 5, 3, 0, 2, 3, 4, 2, 3, 1, 1, 0]
const NOTES: Array[float] = [1.0, 1.1225, 1.2599, 1.3348, 1.4983, 1.6818, 1.8877, 2.0]
const MARGIN := 0.35
const ABOVE := 1.3
const FARTHEST := 12.0

static var _off: StandardMaterial3D
static var _on: StandardMaterial3D

var is_on := false

var _gels: MeshInstance3D
var _glow: MeshInstance3D
var _look: ShaderMaterial
var _strength := 0.0
var _turned := 0.0
var _note := 0
var _next := 0.0
var _hits := PackedVector3Array()
var _ray := 0


func _init() -> void:
	super(&"school_star_lamp", "Star lamp", SIZE)
	mass = 0.4
	made_of = &"metal"
	precious = true
	verb = "Switch on"
	on_use = func(_by: Player) -> void: switch(not is_on)
	_gels = dress(self)
	_glow = MeshInstance3D.new()
	_glow.name = "Glow"
	_glow.top_level = true
	_glow.visible = false
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)


func _ready() -> void:
	add_to_group(GROUP)
	set_process(is_on)
	set_physics_process(is_on)


## The can's own parts, for this and for the one that stands in its box. Gives the stars.
static func dress(onto: Node3D) -> MeshInstance3D:
	Blocks.add_mesh(onto, "Can", SchoolKit.shape("gift/gift", "Can"), Vector3.ZERO)
	var gels := Blocks.add_mesh(onto, "Stars", SchoolKit.shape("gift/gift", "Stars"), Vector3.ZERO)
	if _off == null:
		_off = StandardMaterial3D.new()
		_off.vertex_color_use_as_albedo = true
		_off.roughness = 0.3
		_on = StandardMaterial3D.new()
		_on.vertex_color_use_as_albedo = true
		_on.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_on.albedo_color = Color(1.7, 1.7, 1.7)
	gels.material_override = _off
	return gels


func switch(on: bool) -> void:
	if on == is_on:
		return
	is_on = on
	verb = "Switch off" if on else "Switch on"
	_gels.material_override = _on if on else _off
	Sounds.play(self, "click", LIGHT, -10.0, 1.2 if on else 0.9)
	if on:
		if _look == null:
			_look = ShaderMaterial.new()
			_look.shader = LOOK
			var ball := SphereMesh.new()
			ball.radius = 9.5
			ball.height = 19.0
			ball.radial_segments = 16
			ball.rings = 8
			ball.material = _look
			_glow.mesh = ball
		_note = 0
		_next = 0.7
		_measure_all()
		set_process(true)
		set_physics_process(true)
	var hands := get_parent() as Hands
	if hands != null:
		hands.describe()


func _process(delta: float) -> void:
	_strength = move_toward(_strength, 1.0 if is_on else 0.0, delta / 0.6)
	_turned = fposmod(_turned + TURN * delta, TAU)
	_glow.visible = _strength > 0.0
	if _strength == 0.0 and not is_on:
		set_process(false)
		return
	_glow.global_transform = Transform3D(Basis.IDENTITY, to_global(LIGHT))
	_look.set_shader_parameter(&"lamp", _glow.global_position)
	_look.set_shader_parameter(&"turned", _turned)
	_look.set_shader_parameter(&"strength", _strength)
	_play(delta)


## Once through the song, and then it only turns.
func _play(delta: float) -> void:
	if not is_on or _note >= SONG.size():
		return
	_next -= delta
	if _next > 0.0:
		return
	if SONG[_note] > 0:
		Sounds.play(self, "school_xylophone", LIGHT, -15.0, NOTES[SONG[_note] - 1] * 2.0)
	_note += 1
	_next += BEAT * (1.0 + 0.6 * float(_note) / SONG.size()) # It runs down.


## Walls keep the stars in, so it has to know where they are. One look a tick is enough.
func _physics_process(_delta: float) -> void:
	if not is_on:
		set_physics_process(false)
		return
	_measure(_ray)
	_ray = (_ray + 1) % 26
	_fit()


func _measure_all() -> void:
	_hits.resize(26)
	for i: int in 26:
		_measure(i)
	_fit()


func _measure(which: int) -> void:
	var i := which if which < 13 else which + 1 # Leaves out the middle of the 27.
	var way := Vector3(i % 3 - 1, (i / 3) % 3 - 1, i / 9 - 1).normalized()
	# From above the tables and chairs, which would pass for walls.
	var from := to_global(LIGHT)
	from.y = lerpf(from.y, _reach(from, from + Vector3.UP * ABOVE).y, 0.9)
	_hits[which] = _reach(from, from + way * FARTHEST)


## The first solid thing on the way, or the end of it.
func _reach(from: Vector3, to: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() else to


func _fit() -> void:
	var room := AABB(_hits[0], Vector3.ZERO)
	for hit: Vector3 in _hits:
		room = room.expand(hit)
	_look.set_shader_parameter(&"low", room.position - Vector3.ONE * MARGIN)
	_look.set_shader_parameter(&"high", room.end + Vector3.ONE * MARGIN)
