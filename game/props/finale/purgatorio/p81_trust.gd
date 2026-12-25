class_name P81Trust
extends FinaleAct
## The broken terrace of the envious. Nothing shows which of its slabs hold. With the eyes shut a thread of light
## runs over those that do. The others tilt and fall, and a hand of light sets the player down where they last
## stood safely. On the far side the eyes open on the sun: the stone turns warm, and the wires fall from the
## eyes of the people (P81Row).
##
## The plan is data/finale/p81.json, which tools/finale/land/p81.py writes.

const PLAN := "res://data/finale/p81.json"
const SLABS := "res://art/models/finale_rock/p81_slabs.glb"
const THREAD := preload("res://game/props/finale/purgatorio/p81_thread.gdshader")
const GOLD := preload("res://game/props/finale/purgatorio/p81_gold.gdshader")
const EMBER := preload("res://game/props/finale/purgatorio/p81_ember.gdshader")
const MIST := preload("res://game/props/finale/purgatorio/p81_mist.gdshader")
const HAND := preload("res://game/props/finale/purgatorio/p81_hand.gdshader")
const HAND_DEPTH := preload("res://game/props/finale/purgatorio/p81_hand_depth.gdshader")
const ANGEL := preload("res://game/props/finale/purgatorio/p81_angel.gdshader")
const GLORY := preload("res://game/props/finale/purgatorio/p81_glory.gdshader")
const CLOUDS := preload("res://art/textures/purgatorio_air/clouds.png")
const THICK := 0.6
const HOLDS := 0.95 ## Seconds that a false slab bears the player.
const FELL := -2.4 ## Lower than this nobody stands.
const HAND_SIZE := 14.0
const LIFT_SECONDS := 2.6
const CLOSE := 1.0 ## With shut eyes and this near the thread, even a false slab holds.
const PULL := 1.15 ## How fast someone with shut eyes is drawn back to the thread, at most.
const DAWN_SECONDS := 7.0
const ANGEL_AT := Vector3(-0.4, 1.0, -46.6) # Beside the gate, and shows the way in.
const MISTS: Array[Vector3] = [Vector3(-5.5, 0.42, 34), Vector3(-9.0, 0.5, 46), Vector3(-15.0, 0.55, 60), Vector3(-24.0, 0.6, 80), Vector3(-36.0, 0.6, 110)] # Height, thickness, width of its tile.

var eyes := P81Eyes.new()
var line := PackedVector3Array()
var sunlit := 0.0 ## How far the sun has come through, from 0 to 1.

var _slabs: Dictionary[int, Node3D] = {}
var _solids: Dictionary[int, CollisionShape3D] = {}
var _cells: Dictionary[int, PackedVector2Array] = {} # Around their middles.
var _edges: Dictionary[int, PackedVector2Array] = {} # Of the safe ones, as they are carved.
var _at: Dictionary[int, Vector2] = {}
var _safe: Dictionary[int, bool] = {}
var _giving: Dictionary[int, float] = {} # How long ago it began to give way.
var _break: Vector2
var _along: PackedFloat32Array = []
var _thread := ShaderMaterial.new()
var _gold := ShaderMaterial.new()
var _ember := ShaderMaterial.new()
var _hand := ShaderMaterial.new()
var _light_of_angel := ShaderMaterial.new()
var _glory := ShaderMaterial.new()
var _angel: Node3D
var _palm: MeshInstance3D
var _mists: Array[ShaderMaterial] = []
var _here := 0 # The point of the thread that is nearest to the player.
var _last_safe := Vector3.ZERO
var _carried := 0.0 # Seconds left in the hand.
var _from := Vector3.ZERO
var _hole := Vector2.ZERO
var _to := Vector3.ZERO
var _crossed := false
var _waited := 0.0
var _step_age := 9.0
var _said := false
var _wind: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _heavens: PurgatorioHeavens
var _gray: Dictionary = {}
var _sunny: Dictionary = {}


func slab_under(at: Vector3) -> int:
	if at.z > _break.x + 3.0 or at.z < _break.y - 3.0:
		return -1
	var spot := Vector2(at.x, at.z)
	for id: int in _at:
		if spot.distance_squared_to(_at[id]) < 6.0 and Geometry2D.is_point_in_polygon(spot - _at[id], _cells[id]):
			return id
	return -1


func is_safe(id: int) -> bool:
	return _safe.get(id, false)


func false_slabs() -> Array[int]:
	var result: Array[int] = []
	for id: int in _safe:
		if not _safe[id]:
			result.append(id)
	return result


func middle_of(id: int) -> Vector3:
	return to_global(Vector3(_at[id].x, 0, _at[id].y))


func has_fallen(id: int) -> bool:
	return _giving.has(id) and _giving[id] > HOLDS


func is_carried() -> bool:
	return _carried > 0.0


func focus() -> Vector3:
	if _crossed:
		return super.focus()
	return ahead(14)


## A place on the thread, some points on from the player.
func ahead(points: int) -> Vector3:
	return to_global(line[mini(_here + points, line.size() - 1)] + Vector3.UP * 0.4)


func _build() -> void:
	var plan := Building.read_json(PLAN)
	_break = Vector2(plan.break[0], plan.break[1])
	for point: Array in plan.line:
		line.append(Vector3(point[0], 0.02, point[1]))
	add_child(eyes)
	_heavens = PurgatorioHeavens.of(self)
	var look := FinaleGround.of(self).look
	_gray = look.heavens
	_sunny = look.heavens_after
	var way := Vector3(look.key_a.at[0], look.key_a.at[1], look.key_a.at[2])
	eyes.face_sun(way)
	_lay_slabs(plan.slabs)
	for cell: Array in plan.shore: # The rounded lip of the whole ground, so that nobody sticks in the crack.
		var corners := PackedVector3Array()
		for corner: Array in cell:
			corners.append(Vector3(corner[0], -0.02, corner[1]))
			corners.append(Vector3(corner[0], -THICK, corner[1]))
		_make_solid(corners, Vector3.ZERO)
	_run_thread()
	_spread_mist(way)
	_palm = FinaleFigures.one("p81_hand", _hand)
	_hand.shader = HAND
	_hand.render_priority = P81Eyes.THROUGH + 1
	_palm.scale = Vector3.ONE * HAND_SIZE
	_palm.visible = false
	add_child(_palm)
	var hidden := ShaderMaterial.new()
	hidden.shader = HAND_DEPTH
	hidden.render_priority = P81Eyes.THROUGH
	_palm.add_child(FinaleFigures.one("p81_hand", hidden))
	_seat_angel()
	_wind = loop("loop_moby_masthead_wind", Vector3(6, -3, -13), -16.0, 60.0)
	_wind.play()
	_hum = loop("loop_finale_p81_thread", Vector3.ZERO, -60.0, 60.0)
	var bed := loop("loop_finale_purgatorio", Vector3(4, 5, 0), -16.0, 200.0)
	bed.play()
	_last_safe = line[8]
	_shine(0.0)
	player().stepped.connect(_on_step)


func _show_done() -> void:
	_crossed = true
	_shine(1.0)


func _lay_slabs(all: Array) -> void:
	var model := (load(SLABS) as PackedScene).instantiate()
	var stone := FinaleGround.of(self).material_of("p81")
	for entry: Dictionary in all:
		var id := int(entry.id)
		var slab := pivot(Vector3(entry.at[0], 0, entry.at[1]))
		var piece := model.get_node("slab_%d" % id) as MeshInstance3D
		var shown := part(piece.mesh, Vector3.ZERO, slab)
		shown.material_override = stone
		shown.set_instance_shader_parameter(&"home", slab.position)
		_slabs[id] = slab
		_at[id] = Vector2(entry.at[0], entry.at[1])
		_safe[id] = entry.safe
		var cell := PackedVector2Array()
		var corners := PackedVector3Array()
		for corner: Array in entry.cell:
			cell.append(Vector2(corner[0], corner[1]))
			corners.append(Vector3(corner[0], 0, corner[1]))
			corners.append(Vector3(corner[0], -THICK, corner[1]))
		_cells[id] = cell
		_solids[id] = _make_solid(corners, slab.position)
		var edge := PackedVector2Array()
		for corner: Array in entry.get("edge", []):
			edge.append(Vector2(corner[0], corner[1]))
		_edges[id] = edge
	model.free()


func _make_solid(corners: PackedVector3Array, at: Vector3) -> CollisionShape3D:
	var solid := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = corners
	solid.shape = shape
	solid.position = at
	add_child(solid)
	return solid


## The thread, its gold in the stone for afterward, and the edges along it.
func _run_thread() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := 0.0
	for i: int in line.size():
		if i > 0:
			far += line[i].distance_to(line[i - 1])
		_along.append(far)
	for kind: int in 2:
		for i: int in line.size() - 1:
			for corner: Vector2i in [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var j := i + corner.x
				tool.set_normal((line[mini(j + 1, line.size() - 1)] - line[maxi(j - 1, 0)]).normalized())
				tool.set_uv(Vector2(_along[j], corner.y))
				tool.set_uv2(Vector2(kind, 0))
				tool.add_vertex(line[j])
	var mesh := tool.commit()
	_thread.shader = THREAD
	var shown := part(mesh, Vector3.ZERO)
	shown.material_override = _thread
	shown.custom_aabb = mesh.get_aabb().grow(3.0)
	eyes.show_through(_thread, 2)
	_gold.shader = GOLD
	var seam := part(mesh, Vector3.ZERO)
	seam.material_override = _gold
	seam.custom_aabb = mesh.get_aabb().grow(1.0)
	var edges := SurfaceTool.new()
	edges.begin(Mesh.PRIMITIVE_TRIANGLES)
	for id: int in _safe:
		if not _safe[id]:
			continue
		var edge := _edges[id]
		var count := edge.size()
		for i: int in count:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var j := i + corner.x + count
				var way := (edge[(j + 1) % count] - edge[(j - 1) % count]).normalized()
				var spot := edge[j % count] + Vector2(way.y, -way.x) * 0.045 * (corner.y * 2 - 1)
				edges.set_uv(Vector2(0, corner.y))
				edges.add_vertex(Vector3(spot.x, 0.02, spot.y))
	_ember.shader = EMBER
	part(edges.commit(), Vector3.ZERO).material_override = _ember
	eyes.show_through(_ember)


func _spread_mist(sun_way: Vector3) -> void:
	for sheet: Vector3 in MISTS:
		var plane := PlaneMesh.new()
		plane.size = Vector2(460, 460)
		plane.subdivide_width = 40
		plane.subdivide_depth = 40
		var material := ShaderMaterial.new()
		material.shader = MIST
		material.set_shader_parameter(&"clouds", CLOUDS)
		material.set_shader_parameter(&"thick", sheet.y)
		material.set_shader_parameter(&"meters", sheet.z)
		material.set_shader_parameter(&"height", sheet.x)
		material.set_shader_parameter(&"sun_way", sun_way)
		material.render_priority = -40 - int(sheet.x * -0.5) # The lowest first.
		var shown := part(plane, Vector3(0, sheet.x, 0))
		shown.material_override = material
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mists.append(material)


func _seat_angel() -> void:
	_angel = pivot(ANGEL_AT)
	_angel.rotation.y = 0.12
	_light_of_angel.shader = ANGEL
	var shown := FinaleFigures.one("p81_angel", _light_of_angel)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_angel.add_child(shown)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 9.0
	_glory.shader = GLORY
	_glory.render_priority = -2
	part(quad, Vector3(0, 1.45, -0.5), _angel).material_override = _glory
	_angel.visible = false


func _physics_process(delta: float) -> void:
	_step_age += delta
	_fall_on(delta)
	if _carried > 0.0:
		_carry(delta)
		return
	var at := player_at()
	var in_break := at.z < _break.x + 1.0 and at.z > _break.y - 1.0
	if at.y < FELL or in_break and at.y < -0.45 and player().is_on_floor(): # Down, or caught on a ledge.
		_catch(at)
		return
	_here = _nearest(at)
	if player().is_on_floor():
		var id := slab_under(at)
		var off := Vector2(at.x - line[_here].x, at.z - line[_here].z).length()
		if id == -1:
			if at.y > -0.7:
				var firm := off < 3.0 and (at.z > _break.x + 1.6 or at.z < _break.y - 1.6)
				_last_safe = Vector3(at.x, at.y + 0.05, at.z) if firm else line[_here]
		elif _safe[id]:
			_last_safe = line[_nearest(Vector3(_at[id].x, 0, _at[id].y))]
		elif not _giving.has(id) and not (eyes.are_shut() and off < CLOSE):
			_giving[id] = 0.0
			sound("finale_p81_give", Vector3(at.x, -0.4, at.z), -3.0)
		if eyes.are_shut():
			_draw_to_thread(at, delta)
	_tell(at)
	if not _crossed and not is_done() and at.z < _break.y - 2.6 and at.y > -1.0 and player().is_on_floor():
		_crossed = true


func _process(delta: float) -> void:
	_thread.set_shader_parameter(&"here", _along[_here])
	_ember.set_shader_parameter(&"step_age", _step_age)
	if eyes.amount > 0.0 and not _hum.playing:
		_hum.play()
	elif eyes.amount <= 0.0 and _hum.playing:
		_hum.stop()
	_hum.position = line[mini(_here + 10, line.size() - 1)]
	_hum.volume_db = lerpf(-50.0, -9.0, eyes.amount)
	_wind.volume_db = lerpf(-16.0, -9.0, eyes.amount)
	if is_done():
		eyes.sun = 0.85
		return
	if _crossed:
		eyes.sun = move_toward(eyes.sun, 1.0, delta * 0.45)
		if eyes.amount < 0.7 and not eyes.want_shut() or eyes.amount <= 0.0:
			finish()
			_break_through()


## Afterward the sun comes in and stays.
func _break_through() -> void:
	var tween := create_tween()
	tween.tween_method(_shine, sunlit, 1.0, DAWN_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sound("finale_p81_dawn", player_at() + Vector3.UP * 2.0, -4.0)
	await get_tree().create_timer(2.5, false).timeout
	if is_inside_tree():
		let_mark_go()


func let_mark_go() -> void:
	PurgatorioMark.release(player(), Finale.marks())


## For pictures.
func hold_voice(at: Array, went: float, said := 0.0) -> void:
	get_tree().call_group(&"p81_voices", &"hold", at, went, said)


func _shine(amount: float) -> void:
	sunlit = amount
	var look := FinaleGround.of(self).look
	_heavens.blend(_gray, _sunny, amount)
	var ground := FinaleGround.of(self)
	for which: String in ["key_a", "key_b", "above", "below"]:
		var before: Array = [look[which].color, look[which].energy] if look[which] is Dictionary else look[which]
		var after: Array = look.light_after[which]
		ground.shine(which, Color(String(before[0])).lerp(Color(String(after[0])), amount), lerpf(before[1], after[1], amount))
	for model: Dictionary in look.models:
		ground.material_of(String(model.model)).set_shader_parameter(&"sunlit", amount)
	ground.air.fog_light_color = Color(String(look.fog.color)).lerp(Color(String(look.light_after.fog)), amount)
	ground.air.ambient_light_color = Color(String(look.above[0])).lerp(Color(String(look.light_after.above[0])), amount)
	for mist: ShaderMaterial in _mists:
		mist.set_shader_parameter(&"sunlit", amount)
	_gold.set_shader_parameter(&"strength", smoothstep(0.3, 1.0, amount))
	_angel.visible = amount > 0.3
	_light_of_angel.set_shader_parameter(&"strength", smoothstep(0.35, 0.95, amount))
	_glory.set_shader_parameter(&"strength", smoothstep(0.3, 0.8, amount))
	get_tree().call_group(&"p81_sunlit", &"shine", amount)


func _nearest(at: Vector3) -> int:
	var best := 0
	var close := INF
	for i: int in line.size():
		var far := Vector2(at.x - line[i].x, at.z - line[i].z).length_squared()
		if far < close - (0.4 if absi(i - _here) > 12 else 0.0): # Where it comes near itself, it stays with the part it was on.
			close = far
			best = i
	return best


## With shut eyes and near the thread, the feet find it.
func _draw_to_thread(at: Vector3, delta: float) -> void:
	var walked := Vector3(player().velocity.x, 0, player().velocity.z)
	if walked.length() < 0.3:
		return
	var on := line[_here]
	var heading := (line[mini(_here + 1, line.size() - 1)] - line[maxi(_here - 1, 0)]).normalized()
	var off := Vector3(on.x - at.x, 0, on.z - at.z)
	off -= heading * off.dot(heading)
	var far := off.length()
	if far > 0.06 and far < 1.8:
		player().move_and_collide(global_basis * off.normalized() * minf(far * 2.2, PULL) * delta)


func _on_step(_speed: float) -> void:
	if not eyes.are_shut():
		return
	_step_age = 0.0
	_ember.set_shader_parameter(&"step_at", player().global_position)
	sound("finale_p81_step", player_at(), -7.0, randf_range(0.92, 1.06))


func _tell(at: Vector3) -> void:
	if is_done():
		return
	if not _said and at.z < _break.x + 7.5 and at.z > _break.y:
		_said = true
		say("[Q]  Hold to close your eyes")
	if _crossed and eyes.want_shut():
		_waited += get_physics_process_delta_time()
		if _waited > 3.5:
			_waited = -8.0
			say("[Q]  Let go to open your eyes" if Input.is_action_pressed(P81Eyes.KEY) else "[Q]  Open your eyes")


## False slabs tremble, tilt and go down.
func _fall_on(delta: float) -> void:
	for id: int in _giving:
		if _giving[id] > 6.0:
			continue
		var was := _giving[id]
		_giving[id] += delta
		var age := _giving[id]
		var slab := _slabs[id]
		var axis := Vector3(sin(id * 2.4), 0, cos(id * 2.4))
		if age < HOLDS:
			slab.rotation = axis * (0.10 * age * age + 0.006 * sin(age * 60.0))
			slab.position.y = -0.10 * age * age
			continue
		if was < HOLDS:
			_solids[id].disabled = true
			sound("finale_p81_fall", slab.position, -4.0)
			_dust(slab.position)
		var falls := age - HOLDS
		slab.rotation = axis * (0.10 + falls * 0.9)
		slab.position.y = -0.10 - 4.2 * falls * falls
		if age > 5.0:
			slab.visible = false


func _dust(at: Vector3) -> void:
	var dust := GPUParticles3D.new()
	var how := ParticleProcessMaterial.new()
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	how.emission_box_extents = Vector3(0.9, 0.2, 0.9)
	how.gravity = Vector3(0, -7, 0)
	how.initial_velocity_min = 0.2
	how.initial_velocity_max = 1.1
	how.angular_velocity_min = -200.0
	how.angular_velocity_max = 200.0
	how.scale_min = 0.3
	how.scale_max = 1.5
	dust.process_material = how
	dust.amount = 46
	dust.lifetime = 2.6
	dust.one_shot = true
	dust.explosiveness = 0.85
	var chip := BoxMesh.new()
	chip.size = Vector3(0.10, 0.07, 0.13)
	chip.material = FinaleFigures.stone(Color("#7d8496"))
	dust.draw_pass_1 = chip
	dust.position = at + Vector3.DOWN * 0.4
	add_child(dust)
	dust.emitting = true
	dust.finished.connect(dust.queue_free)


## The hand is under whoever falls.
func _catch(at: Vector3) -> void:
	_carried = LIFT_SECONDS
	_from = at
	var id := slab_under(Vector3(at.x, 0, at.z))
	_hole = _at[id] if id != -1 else Vector2(at.x, at.z)
	_to = _last_safe
	player().frozen = true
	player().set_physics_process(false)
	_palm.visible = true
	sound("finale_p81_hand", at, -4.0)


func _carry(delta: float) -> void:
	_carried -= delta
	var t := 1.0 - clampf(_carried / LIFT_SECONDS, 0.0, 1.0)
	# Down a little, up through the hole, and over to where it was safe.
	var up := _from.lerp(Vector3(_hole.x, 1.3, _hole.y), smoothstep(0.12, 0.62, t))
	up.x = lerpf(_from.x, _hole.x, smoothstep(0.0, 0.2, t))
	up.z = lerpf(_from.z, _hole.y, smoothstep(0.0, 0.2, t))
	up.y -= 0.9 * sin(clampf(t / 0.35, 0.0, 1.0) * PI)
	var at := up.lerp(_to + Vector3.UP * lerpf(1.3, 0.04, smoothstep(0.78, 1.0, t)), smoothstep(0.52, 0.92, t))
	player().place(to_global(at))
	var strength := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.86, 1.0, t))
	_hand.set_shader_parameter(&"strength", strength)
	_palm.rotation.y = player().yaw + PI
	_palm.position = at + Vector3.DOWN * 0.03
	if _carried <= 0.0:
		_palm.visible = false
		player().set_physics_process(true)
		player().frozen = false
		if not is_done() and eyes.times < 3:
			say("[Q]  Hold to close your eyes")


func _exit_tree() -> void:
	if _carried > 0.0 and is_instance_valid(player()):
		player().set_physics_process(true)
		player().frozen = false
