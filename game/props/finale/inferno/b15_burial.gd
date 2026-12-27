class_name B15Burial
extends FinaleAct
## The one tomb without fire. The player climbs in and lies down, and its lid is drawn over them.
## In the dark the fires die away. Then the beams they lie on sink, the foot first, and are the head
## of a stair that leads down out of all of it.
##
## A place on the stair is counted in meters from the head of the tomb toward its foot, which is north.

enum { OPEN, ENTERING, LYING, CLOSING, DARK, SINKING, BELOW }

const TOMB := Vector3(1.0, 0.0, -13.0) # These are the same as in tools/finale/land/b15.py.
const HEAD := 1.65
const HALF := 0.62
const BED := 0.1
const RUN := 9.47
const DEEP := 7.2
const TALL := 0.46
const WALL := 0.17
const BEAMS := 15
const LIES := 4.0 ## Seconds to think again, before the lid moves.
const SHUTS := 7.5
const BLIND := 5.0
const SINKS := 8.5
const STANDS := 3.6 # Where on the stair the player comes to stand.
const EYES := 1.67
const GLEAM := 2.4 # The light on the stair, from below.
const LID_HALF := 0.84
const ASIDE := 1.5 # How much of the lid lies west of the tomb's edge while it is open.
const GRAY := Color("#5c6870")

var state := OPEN
var _gleam: OmniLight3D
var lid := 0.0 ## 0 is open, 1 shut.

var _station: B15Station
var _lid: Node3D
var _lid_solid: CollisionShape3D
var _bed_solid: CollisionShape3D
var _ramp: CollisionShape3D
var _down: Node3D # What lies under the beams, which nobody sees before they sink, nor from far off.
var _beams: Array[Node3D] = []
var _stones: Array[ShaderMaterial] = []
var _beam_stone: ShaderMaterial
var _fires: Array[AudioStreamPlayer3D] = []
var _below: AudioStreamPlayer3D
var _breath: AudioStreamPlayer3D
var _look: Dictionary = {}
var _deep := -1.0
var _heard := 1.0 # How loud the fires are.
var _moving: Tween


static func stair_at(s: float) -> float:
	return BED - DEEP * clampf(s / RUN, 0.0, 1.0)


## A place on the stair, in this prop's space.
static func on_stair(s: float) -> Vector3:
	return Vector3(TOMB.x, stair_at(s), TOMB.z + HEAD - s)


func focus() -> Vector3:
	if is_done():
		var s := TOMB.z + HEAD - player_at().z
		return to_global(on_stair(clampf(s + 4.0, 3.0, 25.0)) + Vector3.UP * 1.2)
	return to_global(TOMB + Vector3.UP * 0.4)


func _build() -> void:
	var field := B15Field.of(self)
	_look = FinaleGround.of(self).look
	var pale := field.stone(Color("#c9cfd2"), 1.1, Vector2(0.10, 0.0))
	_beam_stone = field.stone(Color("#8f959a"), 0.8, Vector2(0.0, 0.0))
	var cover := field.stone(Color("#bcc0c0"), 1.1, Vector2(0.10, 0.0))
	_stones = [pale, cover, _beam_stone]
	for material: ShaderMaterial in _stones:
		material.set_shader_parameter(&"soot", 0.2)
	part(B15Field.thing("dark"), TOMB).material_override = pale
	_lid = pivot(Vector3.ZERO)
	part(B15Field.thing("dark_lid"), Vector3.ZERO, _lid).material_override = cover
	for i: int in BEAMS:
		var beam := part(B15Field.thing("beam_%d" % ((i * 2 + i / 3) % 3)), Vector3.ZERO)
		beam.material_override = _beam_stone
		beam.rotation.y = PI if i % 2 else 0.0
		_beams.append(beam)
	_down = pivot(Vector3.ZERO)
	var stair := field.stone(Color("#8f959a"), 0.8, Vector2(0.0, 1.0))
	var tread := 2.0 * HEAD / BEAMS
	for i: int in int(RUN / tread) - BEAMS + 1:
		var s := (BEAMS + i + 0.5) * tread
		var step := part(B15Field.thing("step_%d" % ((i * 2 + i / 3) % 3)), Vector3(TOMB.x, BED - DEEP / RUN * (BEAMS + i + 1.0) * tread, TOMB.z + HEAD - s), _down)
		step.material_override = stair
		step.scale.x = 0.82 if s < RUN - 3.2 else 1.7
	var sheet := field.stone(Color("#a9aeb0"), 0.5, Vector2(0.0, 0.75))
	sheet.set_shader_parameter(&"depth", 0.12)
	for i: int in (field.places.shelves as Array).size():
		var shelf: Array = field.places.shelves[i]
		# The sheet hangs just before the front of the shelf.
		var sleeper := part(B15Field.thing("asleep"), Vector3(TOMB.x + float(shelf[0]) * 2.01, float(shelf[2]) + 0.01, shelf[1]), _down)
		sleeper.material_override = sheet
		sleeper.rotation.y = PI / 2.0 * (1.0 if i % 3 else -1.0)
		sleeper.scale = Vector3(0.98, 1.0, 0.9)
	_add_solids()
	_station = B15Station.new()
	_station.name = "Station"
	_station.prompt = "Lie down"
	_station.position = TOMB + Vector3(0, 0.3, 0)
	Blocks.add_shape(_station, "Shape", Vector3(1.5, 0.5, 4.3), Vector3(0, 0, 0.4))
	_station.view = Marker3D.new()
	_station.view.top_level = true
	_station.add_child(_station.view)
	add_child(_station)
	_station.began.connect(_climb_in)
	_station.finished.connect(_get_up)
	for at: Vector3 in [Vector3(-9, 1, 16), Vector3(10, 1, 9), Vector3(-10, 1, -8), Vector3(12, 1, -16), Vector3(0, 1, -32)]:
		var fire := loop("loop_b15_fires", at, -5.0, 60.0)
		fire.unit_size = 7.0
		_fires.append(fire)
		fire.play(_fires.size() * 3.1)
	var low := loop("loop_finale_inferno", Vector3(0, 8, -6), -16.0, 120.0)
	low.unit_size = 30.0
	_fires.append(low)
	low.play()
	_below = loop("loop_b15_below", Vector3(TOMB.x, -5.5, -27.0), -60.0, 30.0)
	_below.play()
	_breath = loop("loop_b15_breath", TOMB + Vector3(0, 0.4, 1.2), -60.0, 10.0)
	_gleam = OmniLight3D.new()
	_gleam.position = Vector3(TOMB.x, -4.0, -18.6)
	_gleam.light_color = Color("#a9bccb")
	_gleam.omni_range = 7.5
	_gleam.light_energy = 0.0
	add_child(_gleam)
	_place_lid(0.0)
	_sink(0.0)


func _show_done() -> void:
	state = BELOW
	_gleam.light_energy = GLEAM
	_shut_handle()
	_sink(1.0)
	_open_stair()
	_place_lid(0.0)


# What is in the way ---------------------------------------------------------------------------

func _add_solids() -> void:
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(WALL, TALL + 0.6, 2.0 * (HEAD + WALL)), TOMB + Vector3(side * (HALF + WALL / 2.0), TALL / 2.0 - 0.3, 0))
	_solid(Vector3(2.0 * HALF, TALL + 0.2, WALL), TOMB + Vector3(0, (TALL - 0.2) / 2.0, -HEAD - WALL / 2.0))
	# Up the three steps at its head, over the rim, and down inside.
	var rim := on_stair(-WALL) * Vector3(1, 0, 1) + Vector3.UP * TALL
	_slope(rim + Vector3(0, -TALL - 0.05, 0.86), rim, 2.0 * HALF)
	_slope(rim, rim + Vector3(0, 0.0, -WALL), 2.0 * HALF)
	var meet := (TALL - BED) / (0.96 - DEEP / RUN)
	_slope(rim + Vector3(0, 0, -WALL), rim + Vector3(0, -0.96 * meet, -WALL - meet), 2.0 * HALF)
	_bed_solid = _solid(Vector3(2.0 * HALF, 0.3, 2.0 * HEAD), TOMB + Vector3(0, BED - 0.15, 0))
	_ramp = _slope(on_stair(2.0 * HEAD), on_stair(RUN), 3.0)
	_lid_solid = _solid(Vector3(2.0 * LID_HALF, 0.22, 3.6), Vector3.ZERO)


func _solid(size: Vector3, at: Vector3) -> CollisionShape3D:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	solid.position = at
	add_child(solid)
	return solid


## A slab whose top runs from one place to another, southward to northward.
func _slope(from: Vector3, to: Vector3, wide: float) -> CollisionShape3D:
	var along := to - from
	var solid := _solid(Vector3(wide, 0.3, along.length()), Vector3.ZERO)
	var back := -along.normalized()
	var up := back.cross(Vector3.RIGHT)
	solid.transform = Transform3D(Basis(Vector3.RIGHT, up, back), (from + to) / 2.0 - up * 0.15)
	return solid


## From below, once there is something below.
func _light_beams() -> void:
	_beam_stone.set_shader_parameter(&"shut", 0.0)
	_beam_stone.set_shader_parameter(&"seen", Vector2(0, 1))


func _open_stair() -> void:
	_light_beams()
	_bed_solid.disabled = true
	_slope(on_stair(0.0), on_stair(2.0 * HEAD), 2.0 * HALF)


# The lid --------------------------------------------------------------------------------------

## Slides it from where it leans on the west edge until it lies on all four.
func _place_lid(t: float) -> void:
	lid = t
	var edge := TOMB + Vector3(-HALF - WALL, TALL, 0)
	var west := lerpf(ASIDE, LID_HALF - HALF - WALL, t) # Of the lid's own width, how much is still outside.
	var leans := asin(clampf((TALL - 0.02) / maxf(west, 0.5), 0.0, 1.0))
	leans *= smoothstep(0.55, 0.98, west)
	var turned := Basis(Vector3.BACK, leans)
	_lid.transform = Transform3D(turned * Basis(Vector3.UP, 0.10 * (1.0 - smoothstep(0.35, 0.95, t))), edge + turned * Vector3(LID_HALF - west, 0.055 * (1.0 - smoothstep(0.97, 1.0, t)) + 0.004, 0))
	_lid_solid.transform = _lid.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0))


func _slide_open() -> void:
	if _moving != null and _moving.is_running() or lid == 0.0:
		return
	sound("b15_lid", TOMB, -2.0, 1.1)
	_moving = create_tween()
	_moving.tween_method(_place_lid, lid, 0.0, 5.0).set_trans(Tween.TRANS_SINE)
	_moving.parallel().tween_method(_darken, 1.0, 0.0, 5.0)


## What closes over the player loses its light.
func _darken(t: float) -> void:
	for material: ShaderMaterial in _stones:
		material.set_shader_parameter(&"shut", t if material != _beam_stone or state < SINKING else 0.0)


# The act --------------------------------------------------------------------------------------

func _shut_handle() -> void:
	_station.enabled = false
	_station.collision_layer = 0


func _climb_in() -> void:
	Finale.of(self).bring_lamp() # Nobody can fetch it once the lid is shut.
	state = ENTERING
	var from := player().camera.global_transform
	_station.aim(from)
	var over := to_global(TOMB + Vector3(0, BED + 1.35, HEAD - 0.6))
	var down := to_global(TOMB + Vector3(0, BED + 0.24, HEAD - 0.36))
	_moving = create_tween()
	_moving.tween_method(func(t: float) -> void:
		var at := from.origin.lerp(over, t) + Vector3.UP * 0.25 * sin(t * PI)
		_station.aim(Transform3D(from.basis.orthonormalized().slerp(_facing(-0.55), t), at)), 0.0, 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	_moving.tween_callback(sound.bind("b15_lie", TOMB, -4.0))
	_moving.tween_method(func(t: float) -> void:
		_station.aim(Transform3D(_facing(lerpf(-0.55, 1.40, smoothstep(0.1, 1.0, t))), over.lerp(down, t))), 0.0, 1.0, 3.2).set_trans(Tween.TRANS_SINE)
	_moving.tween_callback(func() -> void:
		state = LYING
		_breath.volume_db = -16.0
		_breath.play()
		_station.say_hint("Walk to get up"))
	_moving.tween_interval(LIES)
	_moving.tween_callback(_close)


## Looking north, and this far up in radians.
func _facing(up: float) -> Basis:
	return global_basis * Basis(Vector3.RIGHT, up)


## The player thought better of it.
func _get_up() -> void:
	if state in [ENTERING, LYING]:
		_moving.kill()
		_breath.stop()
		state = OPEN


func _close() -> void:
	state = CLOSING
	_station.held = true
	_station.say_hint("")
	_shut_handle()
	sound("b15_lid", TOMB + Vector3(-0.5, 0.5, 0), 2.0)
	var lamp_ := _lamp()
	_moving = create_tween()
	_moving.tween_method(func(t: float) -> void:
		# It sticks and goes on, as something that heavy would.
		_place_lid(clampf(t + 0.012 * sin(t * 40.0), 0.0, 1.0))
		_darken(smoothstep(0.72, 1.0, t))
		_station.aim(Transform3D(_facing(1.40 + 0.05 * t), _station.view.global_position)), 0.0, 1.0, SHUTS).set_trans(Tween.TRANS_SINE)
	_moving.parallel().tween_method(func(t: float) -> void: _heard = t, 1.0, 0.25, SHUTS)
	if lamp_ != null:
		_moving.parallel().tween_property(lamp_, "air", 0.0, SHUTS - 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_moving.tween_callback(func() -> void:
		state = DARK
		_place_lid(1.0)
		_darken(1.0)
		_breath.volume_db = -9.0
		sound("b15_shut", TOMB + Vector3(0, 0.5, 0), 0.0))
	_moving.tween_method(func(t: float) -> void:
		_heard = t
		# Nothing can be seen while the head comes forward.
		_station.aim(Transform3D(_facing(lerpf(0.55, 1.45, t / 0.25)), _station.view.global_position)), 0.25, 0.0, BLIND).set_trans(Tween.TRANS_SINE)
	_moving.tween_callback(func() -> void:
		state = SINKING
		_light_beams()
		sound("b15_sink", TOMB + Vector3(0, -0.6, -1.4), 0.0))
	_moving.tween_method(_go_down, 0.0, 1.0, SINKS)
	_moving.tween_callback(_stand)


## The beams sink and the player with them, feet first, until they stand.
func _go_down(t: float) -> void:
	_sink(clampf(t * 1.35, 0.0, 1.0))
	_gleam.light_energy = GLEAM * smoothstep(0.0, 0.6, t)
	var slides := smoothstep(0.28, 0.95, t)
	var rises := smoothstep(0.42, 1.0, t)
	var s := lerpf(0.36, STANDS, slides)
	var sunk := lerpf(BED, stair_at(s), clampf(t * 1.35, 0.0, 1.0) if t < 0.74 else 1.0)
	var at := Vector3(TOMB.x, sunk + lerpf(0.24, EYES, rises), TOMB.z + HEAD - s)
	at.y = minf(at.y, TALL - 0.2 + maxf(s - 2.0, 0.0) * 0.0)
	_station.aim(Transform3D(_facing(lerpf(0.55, -0.22, smoothstep(0.15, 0.9, t))), to_global(at)))
	var lamp_ := _lamp()
	if lamp_ != null:
		lamp_.air = smoothstep(0.55, 1.0, t)
	_breath.volume_db = lerpf(-9.0, -50.0, smoothstep(0.3, 1.0, t))


func _stand() -> void:
	state = BELOW
	_breath.stop()
	_open_stair()
	var who := player()
	who.place(to_global(on_stair(STANDS) + Vector3.UP * 0.05), global_rotation.y, -0.22)
	_station.let_go()
	finish()


func _lamp() -> FinaleLamp:
	for node: Node in player().camera.get_children():
		if node is FinaleLamp:
			return node as FinaleLamp
	return null


## How far the beams have gone down, from 0 to 1. The foot goes first.
func _sink(t: float) -> void:
	var tread := 2.0 * HEAD / BEAMS
	for i: int in BEAMS:
		var share := (i + 0.5) / BEAMS
		var mine := clampf(t * 1.5 - (1.0 - share) * 0.5, 0.0, 1.0)
		mine = mine * mine * (3.0 - 2.0 * mine)
		_beams[i].position = Vector3(TOMB.x, BED - DEEP / RUN * (i + 1.0) * tread * mine, TOMB.z + HEAD - (i + 0.5) * tread)


# While the player is there --------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	var at := player_at()
	var inside := absf(at.x - TOMB.x) < 3.4 and at.z < TOMB.z + HEAD + 0.5
	if at.y < -1.6 and not inside or at.y < BED - DEEP - 2.0 or at.y > 30.0:
		player().place(to_global(on_stair(RUN + 2.0) + Vector3.UP * 0.1 if is_done() and inside else Vector3(1.0, 0.6, -7.6)))
	if state == BELOW and lid > 0.0 and player().station == null and (at.y < -4.2 or at.z > TOMB.z + HEAD - 2.6):
		_slide_open()


## Below, the red goes out of everything.
func _process(_delta: float) -> void:
	var eye := to_local(get_viewport().get_camera_3d().global_position)
	var deep := smoothstep(0.0, -2.6, eye.y)
	if state in [DARK, SINKING]:
		deep = 1.0
	for i: int in _fires.size():
		_fires[i].volume_db = linear_to_db(maxf(0.0005, (_heard if state != BELOW else 1.0) * (1.0 - 0.94 * deep))) + (-5.0 if i < 5 else -16.0)
	_below.volume_db = lerpf(-60.0, -10.0, sqrt(deep)) if state != DARK else -60.0
	B15Field.of(self).visible = state != BELOW or eye.y > -3.2 # Out of sight down there.
	_down.visible = eye.y < -0.5 or state >= SINKING and eye.distance_to(TOMB) < 14.0
	if absf(deep - _deep) < 0.002:
		return
	_deep = deep
	var ground := FinaleGround.of(self)
	ground.shine("key_a", Color(String(_look.key_a.color)), float(_look.key_a.energy) * (1.0 - deep))
	var above := Color(String(_look.above[0])).lerp(GRAY, deep)
	ground.shine("above", above, lerpf(float(_look.above[1]), 0.22, deep))
	ground.shine("below", Color(String(_look.below[0])).lerp(GRAY, deep), lerpf(float(_look.below[1]), 0.10, deep))
	ground.air.ambient_light_color = above
	ground.air.ambient_light_energy = lerpf(float(_look.above[1]), 0.12, deep)
	ground.air.fog_light_color = Color(String(_look.fog.color)).lerp(Color("#2b3338"), deep)
	ground.air.fog_density = lerpf(float(_look.fog.density), 0.022, deep)
