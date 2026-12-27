class_name D91Mars
extends FinaleAct
## Mars: two beams of white dust that cross over a crag, full of sparks. The way up lies along the lower
## beam. Whoever stands where they meet has a small gold light of their own before them. After a few
## breaths without a step it leaves them, one of the sparks comes to meet it, and it runs out along a
## beam and takes its place there. Light goes through all four, and for some seconds the sparks
## are everywhere in the bowl. Then the upright beam carries the player to the gate at its top, and
## afterward up and down as often as they like.
##
## The other props of the level come after this one and find it with `D91Mars.of(self)`.

const BEAM := preload("res://game/props/finale/paradiso/d91_beam.gdshader")
const BEAM_LOW := preload("res://game/props/finale/paradiso/d91_beam_low.gdshader")
const SPARK := preload("res://game/props/finale/paradiso/d91_spark.gdshader")
const THREAD := preload("res://game/props/finale/paradiso/d91_thread.gdshader")
const HALO := preload("res://game/props/finale/paradiso/d91_halo.gdshader")
const HALO_LOW := preload("res://game/props/finale/paradiso/d91_halo_low.gdshader")
const LAND := preload("res://game/props/finale/paradiso/d91_land.gdshader")
const LAND_LOW := preload("res://game/props/finale/paradiso/d91_land_low.gdshader")
const DUST := preload("res://art/textures/d91/dust.webp")
const MEET := Vector3(0, 19.4, -4) # These are the same as in tools/finale/land/d91.py.
const REACH := 54.0
const KNEE := Vector3(0, -0.1, 6.2) # From where they meet: over the first step, and down at the foot of the stair.
const FOOT := Vector3(0, -18.4, 35.0)
const NEAR_GATE := Vector3(0, -14.0, 53.5) # The lower arm goes on over the floor, to just before the gate.
const TOP := 18.0
const CROWN := Vector3(0, 68.05, -6.6) ## Where the upright beam sets the player down.
const LANDING := Vector3(0, 18.05, -1.5) ## And below.
const ROOM := 1.9 ## So near to the middle, the sparks gather.
const HOLD := 1.15 ## And so near, the beam lifts.
const BREATHS := 4.2 ## Seconds to stand still.
const SPARKS := 13000
const OWN := Color(1.0, 0.6, 0.16)
const OWN_SIZE := 2.4
const PLACE := 19.0 ## Meters from the middle, on the right beam: where the player's light stays.
const LIFT_SECONDS := 13.0
const JOIN_SECONDS := 17.0
const TRAIL := 16

var stillness := 0.0 ## From 0 to 1.
var joining := -1.0 ## Seconds since the light left, or -1.
var lifting := 0 ## 1 up, -1 down.

var _beams: Array[ShaderMaterial] = []
var _worn: Array[ShaderMaterial] = [] # Everything that mirrors the beams.
var _sparks: ShaderMaterial
var _was_low := _is_low()
var _thread: ShaderMaterial
var _halo: ShaderMaterial
var _own: FinaleSouls
var _greeter: FinaleSouls
var _splendor: FinaleSouls
var _own_way: Array[Vector3] = []
var _greeter_way: Array[Vector3] = []
var _splendor_way: Array[Vector3] = []
var _splendor_time := -1.0
var _splendor_from := Vector3.ZERO
var _splendor_end := Vector3.RIGHT
var _pulse := -10.0
var _wave := -10.0
var _burst := 0.0
var _gather := 0.0
var _shown := 0.0 # How bright the player's own light is.
var _greeted := -1.0 # Seconds since the star left the right end, or -1.
var _greeter_at := MEET + Vector3(REACH - 1.5, 0, 0)
var _greeter_along := 0.0
var _lift_time := 0.0
var _lift_from := Vector3.ZERO
var _armed := true
var _held := 0.0
var _dusk := 0.0
var _music: AudioStreamPlayer3D


static func of(node: Node) -> D91Mars:
	return FinaleAct.here(node) as D91Mars


## A material of the level, which mirrors the beams and takes the wave of light. `values` are its own.
func wear(shader: Shader, values: Dictionary = {}) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	for id: String in values:
		made.set_shader_parameter(id, values[id])
	_dress(made)
	return made


## The stone of the place, for loose things.
func stone(values: Dictionary = {}) -> ShaderMaterial:
	var all := {"rock_color": load("res://art/textures/moby_rock/color.jpg"), "rock_normal": load("res://art/textures/moby_rock/normal.jpg"), "seen": Vector2(0.8, 0.8), "meters": 2.5,
		"tint": Color("#a8453a"), "second_tint": Color("#6a2038")}
	all.merge(values, true)
	return wear(LAND, all)


## A light goes from somebody in the bowl to the beams, and out along one of them.
func splendor(from: Vector3) -> void:
	if joining >= 0.0:
		return
	_splendor_from = from
	_splendor_time = 0.0
	_splendor_end = Vector3.RIGHT if from.x > 0.0 else Vector3.LEFT
	_splendor_way.fill(from)


## All sparks answer a sound.
func answer() -> void:
	if _pulse < 0.0:
		_pulse = 0.0


func focus() -> Vector3:
	var at := player_at()
	if at.z > 32.0 and at.y < 8.0:
		return to_global(MEET + FOOT + Vector3.UP)
	return to_global(MEET)


func _build() -> void:
	var ground := FinaleGround.of(self)
	for model: String in ["d91", "d91_steps", "d91_crown", "d91_crown_top"]:
		_dress(ground.material_of(model))
	ground.material_of("d91_steps").set_shader_parameter(&"laid", 1.0)
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP]:
		_add_beam(MEET, MEET + way * REACH, 0.0, REACH)
	var down := _lower()
	_add_beam(MEET, MEET + KNEE, 0.0, down, true)
	_add_beam(MEET + KNEE, MEET + FOOT, KNEE.length(), down, true)
	_add_beam(MEET + FOOT, MEET + NEAR_GATE, KNEE.length() + KNEE.distance_to(FOOT), down)
	_add_sparks()
	_add_circle()
	var halo := part(QuadMesh.new(), MEET)
	(halo.mesh as QuadMesh).size = Vector2(2, 2)
	_halo = ShaderMaterial.new()
	_halo.shader = HALO_LOW if _is_low() else HALO
	halo.material_override = _halo
	halo.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(FinaleMotes.new())
	_own = _comet(OWN, OWN_SIZE, _own_way)
	_own.value(&"rays", 0.9)
	_own.value(&"ring", 0.5)
	_greeter = _comet(Color(1.0, 0.93, 0.9), 0.85, _greeter_way)
	_splendor = _comet(Color(1.0, 0.85, 0.75), 1.5, _splendor_way)
	_greeter_way.fill(_greeter_at)
	_own_way.fill(MEET + Vector3.DOWN * 0.3)
	_music = loop("loop_d91_strings", MEET, -9.0, 130.0)
	_music.unit_size = 22.0
	_music.play()
	var bed := loop("loop_finale_paradiso", MEET + Vector3.UP * 4.0, -16.0, 160.0)
	bed.unit_size = 60.0
	bed.play()


func _show_done() -> void:
	_greeted = 100.0
	_dusk = 1.0
	_shown = 1.0
	_own_way.fill(_own_place())
	_greeter_at = _own_place() + Vector3(1.6, 0.35, 0.2)
	_greeter_way.fill(_greeter_at)
	_armed = false
	_shine()


func _exit_tree() -> void:
	if lifting != 0 and player() != null:
		player().frozen = false
		player().gravity = Player.GRAVITY


func _process(delta: float) -> void:
	var at := player_at()
	var time := Time.get_ticks_msec() / 1000.0
	_greet(at, delta, time)
	_stand(at, delta, time)
	_join(delta, time)
	_run_splendor(delta)
	_draw_comet(_own, _own_way, OWN_SIZE * (0.27 + 0.73 * _dusk), OWN, _shown) # It grows with the rest.
	_draw_comet(_greeter, _greeter_way, 0.85, Color(1.0, 0.93, 0.9), 1.0)
	if _pulse >= 0.0:
		_pulse += delta * 17.0
		if _pulse > REACH + 6.0:
			_pulse = -10.0
	if _wave >= 0.0:
		_wave += delta * 17.0
		if _wave > 110.0:
			_wave = -10.0
	_shine()


func _physics_process(delta: float) -> void:
	var who := player()
	var at := player_at()
	if lifting != 0:
		_carry(who, delta)
		return
	if at.y < -5.0 or Vector2(at.x, at.z + 4.0).length() > 80.0: # Out of the land.
		who.place(to_global(Vector3(0, 5.15, 52.0)), 0.0)
		return
	var aside := Vector2(at.x - MEET.x, at.z - MEET.z).length()
	# Whoever falls from the high place comes down slowly.
	who.gravity = 1.6 if at.y > TOP + 2.5 and aside < 45.0 and not who.is_on_floor() else Player.GRAVITY
	if who.gravity < 2.0:
		who.velocity.y = maxf(who.velocity.y, -5.0)
	if not is_done():
		return
	var below := aside < HOLD and at.y > TOP - 0.6 and at.y < TOP + 2.0
	var above := at.y > CROWN.y - 1.5 and aside < HOLD + 0.45
	if aside > HOLD + 0.5 and at.y < TOP + 3.0:
		_armed = true
	_held = _held + delta if (below and _armed and joining < 0.0) or above else 0.0
	if _held > (0.15 if above else 0.7) and not who.frozen:
		lift(1 if below else -1)


## The upright beam takes the player up to the gate, or down.
func lift(way: int) -> void:
	if lifting != 0:
		return
	lifting = way
	_held = 0.0
	_lift_time = 0.0
	_lift_from = player_at()
	player().frozen = true
	sound("d91_lift", _lift_from, -6.0, 1.0 if way > 0 else 0.84)


func _carry(who: Player, delta: float) -> void:
	_lift_time += delta
	var share := clampf(_lift_time / (LIFT_SECONDS if lifting > 0 else LIFT_SECONDS * 0.75), 0.0, 1.0)
	var goal := CROWN if lifting > 0 else LANDING
	var eased := share * share * (3.0 - 2.0 * share)
	var high := goal.y + (1.0 if lifting > 0 else 0.0)
	var at := Vector3(MEET.x, lerpf(_lift_from.y, high, smoothstep(0.0, 0.88, share) if lifting > 0 else eased), MEET.z)
	at = Vector3(lerpf(_lift_from.x, at.x, smoothstep(0.0, 0.2, share)), at.y, lerpf(_lift_from.z, at.z, smoothstep(0.0, 0.2, share)))
	var off := smoothstep(0.86, 1.0, share)
	at = at.lerp(goal, off)
	who.gravity = 0.0
	who.velocity = Vector3.ZERO
	who.global_position = to_global(at)
	if share >= 1.0:
		lifting = 0
		_armed = false
		who.gravity = Player.GRAVITY
		who.frozen = false


func _own_place() -> Vector3:
	return MEET + Vector3(PLACE, 0.15, 0.55)


## The star that ran from the right end to the foot of the cross to greet whoever came there.
func _greet(at: Vector3, delta: float, time: float) -> void:
	if joining >= 0.0 or is_done():
		if joining < 0.0:
			var there := _own_place() + Vector3(1.5 * cos(time * 0.5), 0.5 * sin(time * 0.7), 0.7 * sin(time * 0.5))
			_follow(_greeter_way, _greeter_at.lerp(there, 1.0 - exp(-2.0 * delta)))
			_greeter_at = _greeter_way[0]
		return
	if _greeted < 0.0:
		_greeter_at = MEET + Vector3(REACH - 1.6 + 0.4 * sin(time * 0.8), 0.3 * sin(time * 1.1), 0)
		_follow(_greeter_way, _greeter_at)
		if at.distance_to(MEET + FOOT) < 15.0 or at.y > 2.0 and at.z < 30.0:
			_greeted = 0.0
			sound("d91_run", MEET + Vector3(9, 0, 6), 0.0)
		return
	_greeted += delta
	var run := _greeted / 3.4
	if run < 1.0:
		var share := run * run * (3.0 - 2.0 * run) * 1.55
		if share < 0.55:
			_greeter_at = MEET + Vector3(REACH * (1.0 - share / 0.55), 0, 0)
		else:
			_greeter_at = (MEET + KNEE).lerp(MEET + FOOT, share - 0.55)
		_follow(_greeter_way, _greeter_at)
		_greeter_along = 1.0
		return
	# From there it goes up ahead of the player, and waits where the beams meet.
	var mine := clampf((at - MEET - KNEE).dot((FOOT - KNEE).normalized()) / (FOOT - KNEE).length(), 0.0, 1.0)
	var wanted := clampf(mine - 0.13, 0.0, 1.0) if at.distance_to((MEET + KNEE).lerp(MEET + FOOT, mine)) < 9.0 else _greeter_along
	_greeter_along = move_toward(_greeter_along, wanted, delta * 0.28)
	var there := (MEET + KNEE).lerp(MEET + FOOT, _greeter_along) + Vector3(0.5 * sin(time * 0.9), 0.55 + 0.15 * sin(time * 1.7), 0)
	if _greeter_along < 0.02 and mine < 0.16:
		there = MEET + Vector3(cos(time * 0.8) * 2.3, 1.1 + 0.3 * sin(time * 1.3), sin(time * 0.8) * 2.3)
	_greeter_at = _greeter_at.lerp(there, 1.0 - exp(-3.5 * delta))
	_follow(_greeter_way, _greeter_at)


## Where the beams meet: the sparks make room, and the player's own light can be seen.
func _stand(at: Vector3, delta: float, time: float) -> void:
	var who := player()
	var here := Vector2(at.x - MEET.x, at.z - MEET.z).length() < ROOM and absf(at.y - TOP) < 1.2
	var inside := here and lifting == 0
	_gather = move_toward(_gather, 1.0 if (inside or lifting != 0) else 0.0, delta * (0.6 if inside else 0.9))
	if is_done() or joining >= 0.0:
		return
	var moving := Vector2(who.velocity.x, who.velocity.z).length()
	if here and moving < 0.35 and _shown > 0.35:
		stillness = minf(stillness + delta / BREATHS, 1.0)
	else:
		stillness = maxf(stillness - delta * 0.22, 0.0)
	var was := _shown
	_shown = move_toward(_shown, 0.45 + 0.55 * stillness if here else 0.0, delta * 0.7)
	if was <= 0.0 and _shown > 0.0:
		_own_way.fill(_before_chest(at, time))
		sound("d91_own", at + Vector3.UP * 1.2, -8.0)
	_follow(_own_way, _own_way[0].lerp(_before_chest(at, time), 1.0 - exp(-9.0 * delta)))
	if stillness >= 1.0:
		joining = 0.0
		sound("d91_join", MEET, 2.0)


func _before_chest(at: Vector3, time: float) -> Vector3:
	var way := Vector3(-sin(player().yaw), 0, -cos(player().yaw))
	return at + way * (1.05 + 0.25 * stillness) + Vector3.UP * (1.34 + 0.2 * stillness + 0.03 * sin(time * 1.5))


## The light leaves the player and takes its place.
func _join(delta: float, time: float) -> void:
	if joining < 0.0:
		return
	var before := joining
	joining += delta
	var t := joining
	_shown = 1.0
	if t < 3.2: # It wavers, and the star comes round it.
		var from := _own_way[0]
		var over := MEET + Vector3(0.0, 0.75 * smoothstep(0.0, 3.0, t), 0.0) + Vector3(sin(t * 5.0) * 0.16, sin(t * 7.3) * 0.08, cos(t * 4.0) * 0.12) * (1.0 - t / 3.2)
		_follow(_own_way, from.lerp(over + _ahead() * (1.0 - smoothstep(1.6, 3.2, t)) * 1.2, 1.0 - exp(-3.0 * delta)))
		var wide := lerpf(2.3, 0.35, smoothstep(0.0, 2.8, t))
		var turn := time * 0.8 + t * t * 0.9
		_greeter_at = _greeter_at.lerp(_own_way[0] + Vector3(cos(turn), 0.3 * sin(turn * 1.3), sin(turn)) * wide, 1.0 - exp(-6.0 * delta))
	elif t < 6.4: # Both run out to the end.
		var share := smoothstep(0.0, 1.0, (t - 3.2) / 3.2)
		var out_ := MEET + Vector3(share * (REACH - 1.0), 0.75 * (1.0 - share), 0)
		var turn := t * 5.0
		var apart := 0.4 * (1.0 + share)
		_follow(_own_way, _own_way[0].lerp(out_ + Vector3(0, cos(turn), sin(turn)) * apart, 1.0 - exp(-14.0 * delta)))
		_greeter_at = _greeter_at.lerp(out_ - Vector3(0, cos(turn), sin(turn)) * apart, 1.0 - exp(-14.0 * delta))
	else: # And come back to where they stay.
		var share := smoothstep(7.4, 11.5, t)
		var goal := (MEET + Vector3(REACH - 1.0, 0, 0)).lerp(_own_place(), share)
		_follow(_own_way, _own_way[0].lerp(goal, 1.0 - exp(-3.0 * delta)))
		_greeter_at = _greeter_at.lerp(goal + Vector3(1.5 * cos(time * 0.5), 0.5 * sin(time * 0.7), 0.7 * sin(time * 0.5)), 1.0 - exp(-3.0 * delta))
	_follow(_greeter_way, _greeter_at)
	if before < 3.3 and t >= 3.3:
		_pulse = 0.0
		_wave = 0.0
	if before < 6.0 and t >= 6.0:
		finish()
		var at := player_at()
		if Vector2(at.x - MEET.x, at.z - MEET.z).length() < ROOM + 0.6 and absf(at.y - TOP) < 1.2 and not player().frozen:
			lift(1)
	_burst = smoothstep(3.6, 7.0, t) * (1.0 - smoothstep(12.5, JOIN_SECONDS, t))
	_dusk = smoothstep(3.4, 9.0, t)
	if t >= JOIN_SECONDS:
		joining = -1.0
		_burst = 0.0


func _ahead() -> Vector3:
	return Vector3(-sin(player().yaw), 0, -cos(player().yaw))


func _run_splendor(delta: float) -> void:
	if _splendor_time < 0.0:
		return
	_splendor_time += delta
	var t := _splendor_time
	var near_ := MEET + Vector3(_splendor_end.x * 3.0, 0.2, 0)
	var at := MEET
	if t < 1.9:
		var share := smoothstep(0.0, 1.0, t / 1.9)
		at = _splendor_from.lerp(near_, share) + Vector3.UP * sin(share * PI) * 5.0
	else: # Whirling, as a top does.
		var share := smoothstep(0.0, 1.0, (t - 1.9) / 2.6)
		at = near_.lerp(MEET + _splendor_end * (REACH - 2.0), share) + Vector3(0, cos(t * 9.0), sin(t * 9.0)) * 0.9 * smoothstep(1.9, 2.4, t)
	_follow(_splendor_way, at)
	_draw_comet(_splendor, _splendor_way, 1.5, Color(1.0, 0.85, 0.75), smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(4.0, 5.2, t)))
	if t > 5.2:
		_splendor_time = -1.0


## Everything that a moment changes.
func _shine() -> void:
	var ground := FinaleGround.of(self)
	var key: Dictionary = ground.look.key_a
	var high := 1.0 + 0.22 * _dusk + 1.0 * _burst
	ground.shine("key_a", Color(String(key.color)), float(key.energy) * high)
	var above: Array = ground.look.above
	ground.shine("above", Color(String(above[0])), float(above[1]) * (1.0 + 0.35 * _dusk + 0.8 * _burst))
	var below: Array = ground.look.below
	ground.shine("below", Color(String(below[0])), float(below[1]) * (1.0 + 0.3 * _dusk + 0.6 * _burst))
	ground.tell_sky(&"lit", _dusk)
	var glow := 1.0 + 0.15 * _dusk + 0.35 * _burst
	var camera := get_viewport().get_camera_3d()
	var who := camera.global_position + Vector3.DOWN * 0.35 if camera != null else Vector3.DOWN * 100.0
	var own := to_global(_own_way[0])
	var mine := Vector4(own.x, own.y, own.z, _shown)
	for worn: ShaderMaterial in _worn:
		worn.set_shader_parameter(&"cross_energy", glow)
		worn.set_shader_parameter(&"wave", _wave)
		worn.set_shader_parameter(&"together", _burst)
	if _is_low() != _was_low:
		_was_low = _is_low()
		for beam: ShaderMaterial in _beams:
			beam.shader = BEAM_LOW if _was_low else BEAM
		_halo.shader = HALO_LOW if _was_low else HALO
		for worn: ShaderMaterial in _worn:
			_suit(worn)
	for beam: ShaderMaterial in _beams:
		beam.set_shader_parameter(&"energy", (glow - 0.75 * _burst) * (1.0 - 0.6 * _gather)) # The sparks have left them, or make room.
		beam.set_shader_parameter(&"own", mine)
		beam.set_shader_parameter(&"pulse", _pulse)
		beam.set_shader_parameter(&"who", who)
	_sparks.set_shader_parameter(&"energy", 1.0 + 0.2 * _dusk + 0.5 * _burst)
	_sparks.set_shader_parameter(&"pulse", _pulse)
	_sparks.set_shader_parameter(&"mine", mine)
	_sparks.set_shader_parameter(&"burst", _burst)
	_sparks.set_shader_parameter(&"gather", _gather)
	_sparks.set_shader_parameter(&"who", who)
	_halo.set_shader_parameter(&"energy", (glow + 1.6 * exp(-absf(_pulse) * 0.3) * float(_pulse >= 0.0)) * (1.0 - 0.5 * _gather))
	_thread.set_shader_parameter(&"energy", 0.95 + 0.35 * _dusk + 0.8 * _burst)


## Low has shaders of its own for the stone, the beams and the brightness where they meet. The choice can change at any time.
func _is_low() -> bool:
	return float(Settings.in_use().finale_detail) < 0.25


## Gives the stone the shader that goes with the graphics chosen.
func _suit(material: ShaderMaterial) -> void:
	if material.shader == LAND or material.shader == LAND_LOW:
		material.shader = LAND_LOW if _is_low() else LAND


func _dress(material: ShaderMaterial) -> void:
	_suit(material)
	var there := to_global(MEET)
	material.set_shader_parameter(&"cross_at", Vector4(there.x, there.y, there.z, REACH))
	_worn.append(material)


## How long the lower arm is, down the stair and over the floor.
func _lower() -> float:
	return KNEE.length() + KNEE.distance_to(FOOT) + FOOT.distance_to(NEAR_GATE)


## A piece of an arm. It begins `begin` meters from where they meet, and the whole arm is `whole` long.
func _add_beam(from: Vector3, to: Vector3, begin: float, whole: float, goes_on := false) -> void:
	var way := (to - from).normalized()
	var size := from.distance_to(to)
	var z := Vector3.BACK if absf(way.z) < 0.5 else Vector3.UP
	var right := way.cross(z).normalized()
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(28.0, size + 5.0, 28.0)
	node.mesh = box
	node.transform = Transform3D(Basis(right, way, right.cross(way)), (from + to) / 2.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.sorting_offset = -20.0
	add_child(node)
	var paint := ShaderMaterial.new()
	paint.shader = BEAM_LOW if _is_low() else BEAM
	paint.set_shader_parameter(&"dust", DUST)
	paint.set_shader_parameter(&"half_long", size / 2.0)
	paint.set_shader_parameter(&"begin", begin)
	paint.set_shader_parameter(&"whole", whole)
	paint.set_shader_parameter(&"core_gain", 0.3 if begin > 30.0 else 1.0) # Over the floor it is only dust.
	paint.set_shader_parameter(&"ground", 1.2 if goes_on or begin > 0.0 else 1000.0)
	paint.set_shader_parameter(&"goes_on", 1.0 if goes_on else 0.0)
	node.material_override = paint
	_beams.append(paint)


func _add_sparks() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 91
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	many.mesh = quad
	many.instance_count = SPARKS
	for i: int in SPARKS:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		var aside := absf(dice.randfn(0.0, 0.8)) * (dice.randf_range(2.0, 4.0) if dice.randf() < 0.09 else 1.0) # Some stray.
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), minf(aside, 4.5), dice.randf()))
		var large := dice.randf() < 0.022
		many.set_instance_color(i, Color(float(i % 2), dice.randf(), dice.randf_range(0.94, 1.0) if large else pow(dice.randf(), 2.0) * 0.9, dice.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	_sparks = ShaderMaterial.new()
	_sparks.shader = SPARK
	_sparks.set_shader_parameter(&"meet", to_global(MEET))
	_sparks.set_shader_parameter(&"ground", global_position.y)
	node.material_override = _sparks
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-75, -5, -75), Vector3(150, 95, 150))
	add_child(node)


## The great circle that the beams reach. It stands in the land, and the floor hides its lowest part.
func _add_circle() -> void:
	_thread = ShaderMaterial.new()
	_thread.shader = THREAD
	var stars: Array[Vector3] = []
	for ring: Vector3 in [Vector3(REACH + 0.2, 0.24, 0), Vector3(REACH + 2.8, 0.1, 0)]:
		var line := part(_hoop(ring.x, ring.y), Vector3.ZERO)
		line.material_override = _thread
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 96:
		if i % 24 != 0:
			stars.append(_on_circle(TAU * i / 96.0, REACH + 1.5))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _star()
	many.instance_count = stars.size()
	for i: int in stars.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.95 if i % 2 == 0 else 0.6)), stars[i]))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _thread
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _on_circle(a: float, out: float) -> Vector3:
	return MEET + Vector3(cos(a) * out, sin(a) * out, 0)


func _hoop(out: float, thick: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 280
	for i: int in steps + 1:
		var a := TAU * i / steps
		var at := _on_circle(a, out)
		var way := (_on_circle(a + 0.004, out) - _on_circle(a - 0.004, out)).normalized()
		var side := way.cross((at - MEET).normalized()).normalized()
		var over := side.cross(way)
		for k: int in 7:
			var turn := TAU * k / 6.0
			var normal := side * cos(turn) + over * sin(turn)
			tool.set_uv(Vector2(i / float(steps), 0))
			tool.set_normal(normal)
			tool.add_vertex(at + normal * thick)
	for i: int in steps:
		for k: int in 6:
			var a := i * 7 + k
			for corner: int in [a, a + 7, a + 1, a + 1, a + 7, a + 8]:
				tool.add_index(corner)
	return tool.commit()


## A flat star with eight points, ridged like one of gilded gesso.
func _star() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array[Vector3] = []
	for i: int in 16:
		var r := 1.0 if i % 4 == 0 else 0.62 if i % 2 == 0 else 0.26
		ring.append(Vector3(sin(TAU * i / 16.0), cos(TAU * i / 16.0), 0) * r)
	for side: float in [1.0, -1.0]:
		var top := Vector3(0, 0, 0.16 * side)
		for i: int in 16:
			var a := ring[i]
			var b := ring[(i + 1) % 16]
			tool.set_normal((b - top).cross(a - top).normalized() * side)
			for corner: Vector3 in [top, a, b]:
				tool.set_uv(Vector2(0.1, 0))
				tool.add_vertex(corner)
	return tool.commit()


## A light and those that trail behind it. `way` gets the places it has been.
func _comet(color: Color, size: float, way: Array[Vector3]) -> FinaleSouls:
	var places: Array[Vector3] = []
	for i: int in TRAIL:
		places.append(Vector3.ZERO)
	way.resize(TRAIL * 2)
	var made := FinaleSouls.crowd(places, color, size)
	made.value(&"drift", 0.0)
	made.roam(MEET, 60.0)
	add_child(made)
	for i: int in TRAIL:
		made.tint(i, color, 0.0)
	return made


func _follow(way: Array[Vector3], at: Vector3) -> void:
	if way[0].distance_to(at) > 0.02:
		for i: int in range(way.size() - 1, 0, -1):
			way[i] = way[i - 1]
	else:
		for i: int in range(1, way.size()):
			way[i] = way[i].lerp(way[i - 1], 0.2)
	way[0] = at


func _draw_comet(comet: FinaleSouls, way: Array[Vector3], size: float, color: Color, bright: float) -> void:
	for i: int in TRAIL:
		var share := 1.0 - i / float(TRAIL)
		comet.put(i, way[mini(i * 2, way.size() - 1)], size * (1.0 if i == 0 else 0.5 * share))
		var apart := 1.0 if i == 0 else 0.35 * share * smoothstep(0.02, 0.4, way[0].distance_to(way[mini(i * 2, way.size() - 1)]))
		comet.tint(i, color, bright * apart)
