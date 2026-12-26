class_name P82Release
extends FinaleAct
## "And they the knot of anger go unloosing." The great knot at the heart of the smoke, and seven ropes to
## draw out of it. Take hold of the loose end, and hold the key or walk backward: the rope comes out through
## the hands, pale and clean, and falls into a coil. The next loose end lies a few steps on, round the knot
## by the west. Each clears a part of the smoke. Between them the visions of cantos 15 and 17 come and burst.

const MOSAIC := preload("res://game/props/finale/purgatorio/p82_mosaic.gdshader")
const SPEED := 3.3 ## Meters of rope a second, once it runs.
const GIVES_AFTER := 0.75 # Seconds of pulling before a rope stirs.
const STAND := 4.35 # From the middle of the knot to who pulls.
const CLEARS := 3.4
const FIRST_FREE := 7.0 # Seconds until the last smoke is over the edge.
const FLASH := 1.9
const GRIP := Vector3(0.108, -0.082, 0.0) ## From the wrist to the middle of the rope in the hand, for the left. See tools/finale/p82_hand.py.
const HINT := "Hold [E] or walk backward  Pull"
const RINGS: Array[Vector3] = [Vector3(0.24, 0.62, 6.6), Vector3(1.24, 3.5, 8.25), Vector3(2.27, 3.9, 8.1), Vector3(3.27, 0.62, 6.6), Vector3(4.27, 0.62, 6.4), Vector3(4.86, 0.62, 6.3), Vector3(5.76, 0.62, 6.6)] ## How far round, from the south by the west, how high and how far out.

var rope := 0 ## The one that is next, 7 when all are out.
var meters := 0.0
var is_holding := false

var _knot := P82Knot.new()
var _smoke: P82Smoke
var _people: P82People
var _take: Interactable
var _pulled := 0.0
var _speed := 0.0
var _turning := 0.0
var _away := 0.0
var _last_burst := 0.0
var _time := 0.0
var _hands: Node3D
var _canto: Node3D
var _runs: AudioStreamPlayer3D
var _bed: AudioStreamPlayer3D
var _prayer: AudioStreamPlayer3D
var _day: AudioStreamPlayer3D
var _glow: OmniLight3D
var _end_glow: OmniLight3D


func focus() -> Vector3:
	var at := player_at()
	if at.z > P82People.FIRST + 1.0: # Along the row, from shoulder to shoulder.
		return to_global(P82People.on_row(at.z - 3.5) + Vector3.UP * 1.4)
	return to_global(P82Knot.MIDDLE + P82Knot.way(mini(rope, 6)) * 3.0 + Vector3(0, -2.6, 0))


func capture() -> Dictionary:
	return {"rope": rope, "meters": meters}


func restore(state: Dictionary) -> void:
	if is_done():
		return
	rope = clampi(state.get("rope", 0), 0, P82Knot.ROPES - 1)
	meters = state.get("meters", 0.0)
	_set_scene()


## Goes to a moment of the act, for pictures and tests: 2.5 is the third rope, half drawn.
func show_stage(moment: float, vision := -1, holding := false) -> void:
	rope = floori(moment)
	meters = (moment - rope) * (_knot.full() + P82Knot.DROP)
	_set_scene()
	if vision >= 0:
		_people.appear(vision)
	_hands.hide()
	if holding: # As it looks in the hand. The player of a picture has no hand free.
		_hands.show()
		_move_hands(true)
		_place_end()


func _build() -> void:
	remember()
	_smoke = P82Smoke.of(self)
	_people = P82People.of(self)
	var middle := P82Knot.MIDDLE
	_add_floor()
	var guys: Array[Vector3] = []
	for ring: Vector3 in RINGS:
		var at := Vector3(middle.x - sin(ring.x) * ring.z, ring.y, middle.z + cos(ring.x) * ring.z)
		_add_ring(at, ring.y < 1.0)
		guys.append(at)
	_add_iron_ring(middle + Vector3(0, 6.0, 0), Vector3(0, 0, 1), 0.42, 0.075)
	add_child(_knot)
	_knot.read()
	_knot.build(_smoke, guys)
	_take = handle("Take the rope", Vector3(1.0, 0.9, 1.0), Vector3.ZERO, func(_who: Player) -> void: _hold())
	_glow = lamp(middle, Color(1.0, 0.36, 0.12), 2.2, 9.0)
	_end_glow = lamp(Vector3.ZERO, Color(1.0, 0.78, 0.45), 0.55, 2.4)
	_runs = loop("loop_finale_p82_rope", middle, -60.0, 18.0)
	_bed = loop("loop_finale_p82_smoke", middle, -8.0, 60.0)
	_prayer = loop("loop_finale_p82_prayer", Vector3(-0.7, 1.6, 4), -13.0, 34.0)
	_day = loop("loop_moby_masthead_wind", Vector3(8, 2, -20), -26.0, 90.0)
	_day.play()
	_make_hands()
	FloorManager.when_complete(_cover_gate)
	if not is_done():
		_bed.play()
		_prayer.play()
		_set_scene()


## The gate stands in the smoke too, and so does the stone with the canto.
func _cover_gate() -> void:
	_canto = get_parent().get_node_or_null(^"Canto17") as Node3D
	for id: String in ["On", "Canto17"]:
		var there := get_parent().get_node_or_null(id)
		if there != null:
			_smoke.cover(there)


func _set_scene() -> void:
	for i: int in P82Smoke.PARTS:
		_smoke.clear(i, 1.0 if i < rope else 0.0)
		_knot.hang_guy(i, 1.0 if i < rope else 0.0)
	_knot.show_haul(mini(rope, 6), meters if rope < 7 else _knot.full() + P82Knot.DROP)
	_smoke.set_ember(_heat())
	_glow.light_energy = 2.2 * _heat()
	_place_end()
	if P82View.of(self) != null:
		P82View.of(self).stand(rope)


func _heat() -> float:
	return clampf(1.0 - rope / 7.0 * 0.75 - (meters / (_knot.full() * 7.0)) * 0.7, 0.0, 1.0) if rope < 7 else 0.0


func _place_end() -> void:
	var open := rope < P82Knot.ROPES and not is_holding
	_take.enabled = open
	_take.collision_layer = Interactable.LAYER if open else 0
	_end_glow.visible = rope < P82Knot.ROPES
	if rope >= P82Knot.ROPES:
		return
	var out := P82Knot.way(rope)
	var foot := Vector3(P82Knot.MIDDLE.x, 0, P82Knot.MIDDLE.z)
	_take.position = foot + (out * 2.8 + Vector3.UP * 0.4 if meters <= 0.0 else out * P82Knot.HAND_OUT + Vector3.UP * 0.95)
	_end_glow.position = foot + out * 3.0 + Vector3.UP * 0.55
	if meters <= 0.0: # The end shows what the rope is like under the tar.
		_knot.show_end(rope, 0.95)


func _hold() -> void:
	if rope >= P82Knot.ROPES:
		return
	is_holding = true
	_pulled = 0.0
	_speed = 0.0
	_turning = 0.7
	_away = 0.0
	_place_end()
	_people.burst()
	_hands.show()
	say(HINT)
	sound("finale_p82_take", _hand_at(), -6.0)


func _let_go() -> void:
	is_holding = false
	_speed = 0.0
	_hands.hide()
	player().rumble = 0.0
	_place_end()


func _hand_at() -> Vector3:
	return P82Knot.MIDDLE + P82Knot.hand(mini(rope, 6))


func _physics_process(delta: float) -> void:
	_time += delta
	if _canto != null: # Its letters shine through the smoke, so it is only there from close by.
		_canto.visible = rope >= P82Knot.ROPES or player_at().distance_to(_canto.position) < 6.5
	_knot.visible = rope > 0 or player_at().z < (5.0 if Settings.in_use().finale_detail < 0.25 else 10.0) # Until then the smoke hides it, on Low a little longer.
	if player_at().y < -9.0 or player_at().y > 60.0:
		player().place(to_global(Vector3(P82Knot.MIDDLE.x, 0.3, P82Knot.MIDDLE.z) + P82Knot.way(mini(rope, 6)) * 5.4))
	if is_holding:
		_pull(delta)
	var loud := clampf(_speed / SPEED, 0.0, 1.0)
	_runs.volume_db = lerpf(-46.0, -7.0, sqrt(loud))
	_runs.pitch_scale = lerpf(0.7, 1.05, loud)
	if loud > 0.01 and not _runs.playing:
		_runs.play()
	elif loud <= 0.01 and _runs.playing:
		_runs.stop()


func _pull(delta: float) -> void:
	var who := player()
	var input := Input.get_vector(&"left", &"right", &"forward", &"back")
	var out := global_basis * P82Knot.way(rope)
	var wish := Vector3(input.x, 0, input.y).rotated(Vector3.UP, who.yaw)
	var backs := wish.dot(out) > 0.4
	# Whoever walks away to the side or toward the knot has let go.
	_away = _away + delta if input != Vector2.ZERO and not backs else 0.0
	if _away > 0.35 or who.frozen or who.station != null:
		_let_go()
		return
	_stand_there(delta, backs)
	var pulling := Input.is_action_pressed(&"interact") or backs
	_pulled = _pulled + delta if pulling else 0.0
	if pulling and _pulled > GIVES_AFTER:
		# Hand over hand, and quicker as less of it is still in the knot.
		var stroke := 0.62 + 0.38 * sin(_time * 5.4)
		var share := meters / _knot.full()
		_speed = move_toward(_speed, SPEED * stroke * lerpf(0.75, 1.45, share), delta * 7.0)
	else:
		_speed = move_toward(_speed, 0.0, delta * 9.0)
	who.rumble = 0.0035 + 0.004 * _speed / SPEED if pulling else 0.0
	if pulling and _pulled - delta <= 0.0:
		sound("finale_p82_strain", _hand_at(), -5.0, 0.9 + 0.03 * rope)
	if _speed > 0.0:
		meters += _speed * delta
		_knot.show_haul(rope, meters)
		_smoke.set_ember(_heat())
		_glow.light_energy = 2.2 * _heat()
	_move_hands(pulling)
	if meters >= _knot.full():
		_come_free()


## Keeps the player behind the rope while they hold it, and turns them to the knot at first.
func _stand_there(delta: float, backs: bool) -> void:
	var who := player()
	var foot := Vector3(P82Knot.MIDDLE.x, 0, P82Knot.MIDDLE.z) + P82Knot.way(rope) * (STAND + (0.12 if backs else 0.0))
	var off := foot - player_at()
	off.y = 0.0
	if off.length() > 0.04:
		who.move_and_collide(global_basis * off.limit_length(2.6 * delta))
	who.velocity.x *= 0.2
	who.velocity.z *= 0.2
	if _turning > 0.0:
		_turning -= delta
		var toward := global_basis * -P82Knot.way(rope)
		who.yaw = lerp_angle(who.yaw, atan2(-toward.x, -toward.z), minf(1.0, delta * 7.0))
		who.pitch = lerpf(who.pitch, -0.04, minf(1.0, delta * 5.0))


func _come_free() -> void:
	var gone := rope
	var from := meters
	rope += 1
	meters = 0.0
	_let_go()
	P82View.of(self).stand(rope)
	sound("finale_p82_free", _hand_at(), -2.0, 1.0 - 0.02 * gone)
	var who := player()
	who.rumble = 0.012
	create_tween().tween_property(who, "rumble", 0.0, 0.7)
	# The end falls after the rest, and the ring rope of this loop with it.
	var falls := create_tween().set_parallel()
	falls.tween_method(func(drawn: float) -> void:
		if gone == P82Knot.ROPES - 1:
			_knot.show_haul(gone, drawn)
		else:
			_knot.drop_end(gone, drawn), from, _knot.full() + P82Knot.DROP, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	falls.tween_method(func(slack: float) -> void: _knot.hang_guy(gone, slack), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	falls.tween_callback(sound.bind("finale_p82_coil", P82Knot.MIDDLE + P82Knot.coil_middle(gone) + Vector3.UP * 0.2, -4.0)).set_delay(0.35)
	if gone == P82Knot.ROPES - 1:
		_all_gone()
		return
	var clears := create_tween()
	clears.tween_method(func(amount: float) -> void: _smoke.clear(gone, amount), 0.0, 1.0, CLEARS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_flash(FLASH)
	sound("finale_p82_gust", P82Knot.MIDDLE - P82Knot.way(gone) * 6.0, -3.0, 0.95 + 0.03 * gone)
	_knot.show_haul(rope, 0.0, false)
	_place_end()
	var next := create_tween()
	next.tween_interval(1.5)
	next.tween_callback(func() -> void:
		if rope == gone + 1 and not is_holding:
			_people.appear(gone))


## The light that breaks in.
func _flash(strength: float) -> void:
	var air := FinaleGround.of(self).air
	var rest: float = FinaleGround.of(self).look.get("exposure", 1.0)
	var tween := create_tween()
	tween.tween_property(air, "tonemap_exposure", rest * strength, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(air, "tonemap_exposure", rest, 2.4).set_trans(Tween.TRANS_SINE)


func _all_gone() -> void:
	_people.burst()
	_place_end()
	sound("finale_p82_rush", P82Knot.MIDDLE, 2.0)
	_flash(2.3)
	var tween := create_tween().set_parallel()
	tween.tween_method(func(amount: float) -> void: _smoke.clear(6, amount), 0.0, 1.0, FIRST_FREE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_method(_smoke.set_ember, _smoke.ember, 0.0, 2.0)
	tween.tween_property(_glow, "light_energy", 0.0, 2.0)
	tween.tween_property(_bed, "volume_db", -50.0, 4.0)
	tween.tween_property(_prayer, "volume_db", -24.0, 6.0)
	tween.tween_property(_day, "volume_db", -13.0, 5.0)
	tween.tween_method(_gild, 0.0, 0.55, 4.0).set_delay(2.0)
	tween.tween_callback(func() -> void:
		finish()
		PurgatorioMark.release(player(), Finale.marks())).set_delay(4.2)
	tween.tween_callback(func() -> void: P82View.of(self).fly()).set_delay(5.0)
	tween.chain().tween_callback(func() -> void:
		_smoke.vanish()
		_prayer.stop()
		P82Finds.of(self).wake()
		create_tween().tween_method(_gild, 0.55, 0.16, 9.0))


## The clean rope shines when the light comes.
func _gild(amount: float) -> void:
	_knot.material.set_shader_parameter(&"golden", amount)


func _show_done() -> void:
	rope = P82Knot.ROPES
	_knot.show_free()
	for i: int in P82Knot.GUYS:
		_knot.hang_guy(i, 1.0)
	_knot.material.set_shader_parameter(&"golden", 0.16)
	_smoke.vanish()
	_glow.light_energy = 0.0
	_place_end()
	_day.volume_db = -13.0
	FloorManager.when_complete(func() -> void:
		P82View.of(self).stand(rope)
		P82View.of(self).fly(false)
		P82Finds.of(self).wake())


func _add_floor() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 8.4
	plane.subdivide_depth = 8
	plane.subdivide_width = 8
	var floor_ := part(plane, Vector3(P82Knot.MIDDLE.x, 0.022, P82Knot.MIDDLE.z))
	var material := ShaderMaterial.new()
	material.shader = MOSAIC
	material.set_shader_parameter(&"smoke_noise", P82Smoke.noise())
	floor_.material_override = material
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke.cover(floor_)


## An iron ring, on a post of its own or in the rock.
func _add_ring(at: Vector3, on_post: bool) -> void:
	var out := Vector3(at.x - P82Knot.MIDDLE.x, 0, at.z - P82Knot.MIDDLE.z).normalized()
	_add_iron_ring(at, out.cross(Vector3.UP), 0.17, 0.032)
	if not on_post:
		var plate := part(Blocks.rounded_mesh(Vector3(0.5, 0.5, 0.16), 0.03, "metal_dark"), at + out * 0.22)
		plate.rotation.y = atan2(out.x, out.z)
		plate.material_override = FinaleFigures.stone(Color("#2b2624"), 0.5, 0.5, 0.0)
		_smoke.cover(plate)
		return
	var outline: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.30, 0.0), Vector2(0.30, 0.10), Vector2(0.235, 0.14), Vector2(0.20, 0.22), Vector2(0.185, 0.42), Vector2(0.20, 0.60), Vector2(0.27, 0.68), Vector2(0.28, 0.76), Vector2(0.20, 0.84), Vector2(0.0, 0.88)]
	var post := part(Shapes.lathe(PackedVector2Array(outline), null, 28), Vector3(at.x, 0, at.z) + out * 0.2)
	post.material_override = P82People.marble()
	_smoke.cover(post)
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.28
	shape.height = 0.86
	solid.shape = shape
	solid.position = post.position + Vector3.UP * 0.43
	add_child(solid)


func _add_iron_ring(at: Vector3, through: Vector3, wide: float, thick: float) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = wide - thick
	torus.outer_radius = wide + thick
	torus.rings = 32
	torus.ring_segments = 12
	var ring := part(torus, at)
	ring.basis = Basis(Quaternion(Vector3.UP, through.normalized()))
	ring.visibility_range_end = 0.0
	ring.material_override = FinaleFigures.stone(Color("#352c28"), 0.42, 0.6, 0.0)
	_smoke.cover(ring)


## Two hands on the rope, and the sleeves of a pilgrim's gown.
func _make_hands() -> void:
	_hands = pivot(Vector3.ZERO)
	for left: bool in [true, false]:
		var skin := FinaleFigures.stone(Color("#d9ab8c"), 0.55, 0.0, 0.0, Color(0.075, 0.038, 0.026))
		skin.set_shader_parameter(&"seen", Vector2(0.7, 0.5))
		var wool := FinaleFigures.stone(Color("#8f8a80"), 1.0, 0.0, 0.0, Color(0.035, 0.031, 0.027))
		wool.set_shader_parameter(&"seen", Vector2(0.8, 0.35))
		var both := Node3D.new()
		both.name = "Left" if left else "Right"
		for made: Array in [["p82_hand", skin], ["p82_sleeve", wool]]:
			var material := made[1] as ShaderMaterial
			for of_stone: StringName in [&"marks", &"pits", &"wear"]: # Skin and wool have none of it.
				material.set_shader_parameter(of_stone, 0.0)
			material.set_shader_parameter(&"grime", 0.35)
			material.set_shader_parameter(&"dust", Color(0.5, 0.48, 0.44, 0.0))
			material.set_shader_parameter(&"differ", 0.0) # Both sleeves are of one gown.
			var shape := FinaleFigures.one(made[0] if left else String(made[0]) + "_r", material)
			shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			both.add_child(shape)
		_hands.add_child(both)
	_hands.hide()


## Hand over hand: one draws the rope back while the other reaches ahead.
func _move_hands(pulling: bool) -> void:
	var out := P82Knot.way(rope)
	_hands.position = _hand_at()
	_hands.rotation.y = atan2(out.x, out.z) # Its -Z is toward the knot.
	for i: int in 2:
		var hand := _hands.get_node("Left" if i == 0 else "Right") as Node3D
		var side := -1.0 if i == 0 else 1.0
		var beat := sin(_time * 2.7 + PI * i) if pulling and _speed > 0.0 else -0.35 + 0.7 * i
		var reach := clampf(beat * 1.5, -1.0, 1.0)
		var lifted := 0.05 * maxf(cos(_time * 2.7 + PI * i), 0.0) if _speed > 0.0 else 0.0
		var held := _hand_at() + out * (0.24 + 0.14 * reach)
		var ahead := -out
		if meters > 0.5:
			# It lies along the rope, which bends behind the hands on its way to the coil.
			var s := meters - 0.24 - 0.14 * reach
			held = _knot.along(rope, s)
			ahead = _knot.along(rope, s + 0.07) - _knot.along(rope, s - 0.07)
		hand.basis = Basis.looking_at(_hands.basis.inverse() * ahead, Vector3.UP)
		hand.position = _hands.transform.affine_inverse() * held + Vector3.UP * lifted - hand.basis * Vector3(-side * GRIP.x, GRIP.y, GRIP.z)
