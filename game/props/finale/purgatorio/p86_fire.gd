class_name P86Fire
extends FinaleAct
## The wall of fire, and the act: courage. The fire stands across the whole terrace. Nothing
## in it pushes or hurts. Close up its heat and noise grow and the walk slows, and one step
## inside it is white and still. On the far side the lamp goes out, because the day begins.
##
## Its sheets are drawn from whichever side the player stands on. Inside there are none, only
## the hall of glass.

const FLAMES := preload("res://art/textures/p86_fire/flames.png")
const FLAME := preload("res://game/props/finale/purgatorio/p86_flame.gdshader")
const EMBERS := preload("res://game/props/finale/purgatorio/p86_embers.gdshader")
const SPARK := preload("res://game/props/finale/purgatorio/p86_spark.gdshader")
const BURNING := preload("res://game/props/finale/purgatorio/p86_burning.gdshader")
const GLASS := preload("res://game/props/finale/purgatorio/p86_glass.gdshader")
const SOUL := preload("res://game/props/finale/purgatorio/p86_soul.gdshader")
const JET := preload("res://game/props/finale/purgatorio/p86_jet.gdshader")
const HEAT := preload("res://game/props/finale/purgatorio/p86_heat.gdshader")
const HAND := preload("res://game/props/finale/purgatorio/p86_hand.gdshader")
const FRONT := 5.6 ## Where the fire begins, on either side of x = 0.
const DEEP := 5.0 ## Where the hall in it begins.
const NEAR := 9.0 ## From where it can be felt.
const ACROSS := 16.0
const SLOW := 0.5 ## How much of the player's pace is left in the fire.
## The sheets from the front one back: how deep in the fire, height, meters for one picture, moment, wind, heat and cover.
const SHEETS: Array[Array] = [[0.0, 4.2, 4.6, 0.0, 0.7, 0.95, 0.65], [0.5, 9.5, 7.5, 1.7, 1.8, 0.95, 0.75], [1.1, 13.0, 9.0, 3.1, 2.6, 1.0, 0.85], [1.9, 15.5, 11.0, 4.4, 3.2, 1.05, 0.9]]
## Who walks there: figure, size, and whether they come from the cliff.
const WALKERS: Array[Array] = [["p86_walk_a", 1.0, true], ["p86_walk_b", 1.0, false], ["p86_walk_c", 0.98, true], ["p86_walk_b", 1.04, false], ["p86_walk_a", 0.97, true], ["p86_walk_c", 1.02, false]]
const BURSTS := 22 ## Of fire on their way out of each crack at once.
## Who is in the glass: figure, x, how far from the middle of the hall, and the way they look. The glass is
## uneven, so each stands where hall() in tools/finale/land/p86.py has its wall.
const SUNK: Array[Array] = [["walk_a", -3.7, -2.36, 55.0], ["embrace_a", -2.54, -1.93, 90.0], ["embrace_b", -2.06, -1.93, -90.0], ["elder_c", -0.9, -1.82, 12.0], ["lady", 0.35, -2.35, -10.0], ["embrace_b", 1.45, -2.39, 90.0], ["embrace_a", 1.93, -2.39, -90.0],
	["look_out", 3.2, -2.12, -20.0], ["look_out", -3.35, 2.22, 165.0], ["dance_c", -1.9, 1.91, 180.0], ["walk_b", -0.45, 2.03, 115.0], ["elder_c", 0.8, 2.45, 190.0], ["walk_c", 2.0, 2.31, -115.0], ["lady", 3.3, 2.07, 200.0]]
const ROUND := 17.0 ## Seconds in which two come, meet, embrace and go on.

var inside := false

var _sheets: Node3D # Turned to the side of the player.
var _fronts: Array[ShaderMaterial] = []
var _pairs: Array[Dictionary] = []
var _watcher: MeshInstance3D
var _hall: Node3D
var _terrace: Array[MeshInstance3D] = [] # Its rock would come up through the floor of the hall.
var _over := ColorRect.new()
var _paint := ShaderMaterial.new()
var _roar: AudioStreamPlayer3D
var _low: AudioStreamPlayer3D
var _hush: AudioStreamPlayer3D
var _hand: Node3D
var _hand_paint := ShaderMaterial.new()
var _raising: Tween
var _time := 0.0
var _slowed := false
var _lost_mark := false


func focus() -> Vector3:
	return to_global(Vector3(-FRONT, 1.6, P86Scene.arc(-FRONT)) if player_at().x < 0.0 else Vector3(9.0, 2.0, 19.4))


## 0 far from the fire, 1 at its edge and in it.
func closeness(at: Vector3) -> float:
	if at.y > 4.0 or absf(at.z - 19.0) > 9.0:
		return 0.0
	return clampf(1.0 - (absf(at.x) - FRONT) / (NEAR if at.x < 0.0 else NEAR * 0.5), 0.0, 1.0)


func _build() -> void:
	_light_sheets()
	_open_cracks()
	_send_walkers()
	_blow_hall()
	_wall_in()
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_paint.shader = HEAT
	_over.material = _paint
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.visible = false
	layer.add_child(_over)
	_roar = loop("loop_p86_fire", Vector3(-3.0, 3.0, 19.5), -4.0, 60.0)
	_roar.unit_size = 7.0
	_low = loop("loop_p86_deep", Vector3(0.0, 2.0, 19.5), -8.0, 40.0)
	_hush = loop("loop_p86_glass", Vector3(0.0, 2.0, 19.5), -60.0, 40.0)
	for speaker: AudioStreamPlayer3D in [_roar, _low, _hush]:
		speaker.play()
	_hand_paint.shader = HAND
	_hand_paint.set_shader_parameter(&"at", Vector3(-0.155, 1.40, 0.592))
	_hand = pivot(Vector3.ZERO)
	_hand.visible = false
	var skin := MeshInstance3D.new()
	skin.mesh = FinaleFigures.mesh("p86_hand")
	skin.material_override = _hand_paint
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It was sculpted at the end of a whole arm. Here its palm is turned up, and its fingers away.
	skin.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 2.25), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0.16, -1.40, -0.54))
	_hand.add_child(skin)
	handle("Hold out a hand", Vector3(0.3, 1.4, 3.4), Vector3(-FRONT - 0.1, 1.2, P86Scene.arc(-FRONT)), func(_player: Player) -> void: _raise_hand())


func _exit_tree() -> void:
	var who := player()
	if who != null and _slowed:
		who.pace = _usual_pace()
		who.camera.h_offset = 0.0
		who.camera.v_offset = 0.0


func _process(delta: float) -> void:
	_time += delta
	var scene := P86Scene.of(self)
	var seen := scene.night.visible
	var at := scene.eye()
	_inside(at)
	_sheets.visible = seen and not inside
	if _hall.visible != inside:
		_hall.visible = inside
		for rock: MeshInstance3D in _terrace:
			rock.visible = not inside
	if not seen:
		return
	_sheets.scale.x = 1.0 if at.x < 0.0 else -1.0 # Mirrored for whoever is behind it.
	_walk(at)


func _physics_process(delta: float) -> void:
	var who := player()
	if who == null:
		return
	var at := player_at()
	_feel(who, at, delta)
	if at.y < -4.0 or (at.y < P86Scene.TOP - 5.0 and at.x > 40.0):
		_put_back(who, at)
	if at.x > FRONT and at.x < 34.0 and at.y < 13.0 and at.y > -1.0:
		if not is_done():
			finish()
		if not Facts.has(Finale.LAMP_OUT):
			Finale.of(self).put_out_lamp()


## Whoever steps off the edge stands on it again.
func _put_back(who: Player, at: Vector3) -> void:
	if at.x > 36.0:
		var toward := (Vector2(81.0, -3.0) - Vector2(at.x, at.z))
		var inner := Vector2(at.x, at.z)
		for i: int in 60: # Back in over the rim.
			inner += toward.normalized() * 0.6
			if P86Garden.is_ground(inner):
				break
		inner += toward.normalized() * 1.6
		who.place(to_global(Vector3(inner.x, P86Garden.height(inner) + 0.3, inner.y)))
	else:
		var x := clampf(at.x, -39.0, 10.5)
		if Vector2(at.x, at.z).length() < 8.0: # Put here by no gate, in the middle of the rock.
			x = -37.0
		who.place(to_global(Vector3(x, 0.3, P86Scene.arc(x))))


func _usual_pace() -> float:
	return lerpf(Finale.HEAVY, Finale.LIGHT, 1.0 - Finale.marks() / 7.0)


func _inside(at: Vector3) -> void:
	inside = absf(at.x) < DEEP and at.y < 5.0 and at.y > -2.0 and absf(at.z - 19.5) < 4.5


func _feel(who: Player, at: Vector3, delta: float) -> void:
	var close := closeness(at)
	var here := absf(at.x) < DEEP and close > 0.99
	var white := close * exp(-pow((absf(at.x) - DEEP) / 0.55, 2.0)) * 1.25 if close > 0.9 else 0.0
	_over.visible = close > 0.02 and get_viewport().get_camera_3d() == who.camera
	if _over.visible:
		_over.size = get_viewport().get_visible_rect().size
		_paint.set_shader_parameter(&"heat", 0.0 if here else pow(close, 1.8))
		_paint.set_shader_parameter(&"white", clampf(white, 0.0, 1.0))
		_paint.set_shader_parameter(&"wide", _over.size.x / maxf(_over.size.y, 1.0))
	if close > 0.0 or _slowed:
		_slowed = close > 0.0
		who.pace = _usual_pace() * lerpf(1.0, SLOW, smoothstep(0.35, 1.0, close))
		var shake := 0.0 if here else pow(close, 3.0) * 0.011
		who.camera.h_offset = (sin(_time * 31.0) + sin(_time * 47.0)) * shake
		who.camera.v_offset = (sin(_time * 37.0) + sin(_time * 53.0)) * shake
	var quiet := 1.0 - exp(-7.0 * delta)
	_roar.volume_db = lerpf(_roar.volume_db, -34.0 if here else lerpf(-7.0, 1.0, close), quiet)
	_low.volume_db = lerpf(_low.volume_db, -22.0 if here else lerpf(-14.0, 0.0, close), quiet)
	_hush.volume_db = lerpf(_hush.volume_db, -8.0 if here else -60.0, quiet)
	if here and not _lost_mark and not is_done() and at.x > -2.6:
		_lost_mark = true
		_hand.visible = false
		PurgatorioMark.release(player(), 0)


## The hand comes up into view, and in the fire nothing happens to it.
func _raise_hand() -> void:
	if _raising != null and _raising.is_running():
		return
	if _hand.get_parent() != player().camera:
		_hand.reparent(player().camera, false)
		tree_exiting.connect(_hand.queue_free)
	var low := Transform3D(Basis.from_euler(Vector3(-0.5, 0.0, 0.0)), Vector3(0.24, -0.85, -0.32))
	_hand.visible = true
	_hand.transform = low
	_hand_paint.set_shader_parameter(&"white", 0.0)
	_hand_paint.set_shader_parameter(&"mark", 1.0 if Finale.marks() > 0 else 0.0)
	_hand_paint.set_shader_parameter(&"gone", 0.0)
	_raising = create_tween()
	_raising.tween_property(_hand, ^"position", Vector3(0.13, -0.20, -0.42), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_raising.parallel().tween_property(_hand, ^"rotation:x", 0.35, 1.1).set_trans(Tween.TRANS_SINE)
	_raising.tween_interval(2.2)
	_raising.tween_property(_hand, ^"position", low.origin, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_raising.tween_callback(func() -> void: _hand.visible = false)


func _sheet(across: float, tall: float, steps: Vector2i) -> Mesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(across, tall)
	plane.orientation = PlaneMesh.FACE_X
	plane.subdivide_width = steps.x
	plane.subdivide_depth = steps.y
	return plane


func _light_sheets() -> void:
	# The front of the fire is at -FRONT from here, whichever way this is turned.
	_sheets = pivot(Vector3(0, 0, 0))
	var middle := P86Scene.arc(FRONT) + 1.2
	var body := part(_sheet(ACROSS, 15.0, Vector2i(10, 10)), Vector3(-FRONT + 2.6, 7.2, middle), _sheets)
	var embers := ShaderMaterial.new()
	embers.shader = EMBERS
	embers.set_shader_parameter(&"flames", FLAMES)
	embers.set_shader_parameter(&"across", ACROSS)
	embers.set_shader_parameter(&"tall", 15.0)
	embers.render_priority = -6
	body.material_override = embers
	for i: int in SHEETS.size():
		var how: Array = SHEETS[i]
		var tall: float = how[1]
		var sheet := part(_sheet(ACROSS, tall, Vector2i(16, 12)), Vector3(-FRONT + float(how[0]), tall / 2.0 - 0.25, middle), _sheets)
		var paint := _flame(how[3], how[2], ACROSS, tall, how[4], how[5], how[6])
		paint.render_priority = -1 - i
		sheet.material_override = paint
		_fronts.append(paint)
	for node: Node in _sheets.get_children():
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(node as MeshInstance3D).extra_cull_margin = 4.0
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	many.mesh = quad
	many.instance_count = 260
	var dice := RandomNumberGenerator.new()
	dice.seed = 86
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(dice.randf_range(13.5, 24.0), dice.randf_range(0.8, 2.2), dice.randf_range(0.2, 1.2), dice.randf()))
	many.custom_aabb = AABB(Vector3(-10, -1, 4), Vector3(20, 18, 26))
	var sparks := MultiMeshInstance3D.new()
	sparks.multimesh = many
	sparks.position = Vector3(-FRONT + 1.0, 0, 0)
	var glow := ShaderMaterial.new()
	glow.shader = SPARK
	glow.render_priority = 2
	sparks.material_override = glow
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheets.add_child(sparks)


func _flame(moment: float, wide: float, across: float, tall: float, lean: float, heat: float, cover: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = FLAME
	paint.set_shader_parameter(&"flames", FLAMES)
	for row: Array in [[&"moment", moment], [&"wide", wide], [&"across", across], [&"tall", tall], [&"lean", lean], [&"heat", heat], [&"cover", cover], [&"shift", moment * 3.7]]:
		paint.set_shader_parameter(row[0], row[1])
	return paint


## "There the embankment shoots forth flames of fire": out of the cracks in the cliff, too.
func _open_cracks() -> void:
	var scene := P86Scene.of(self)
	var cracks: Array = P86Scene.data().jets
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	many.mesh = quad
	many.instance_count = cracks.size() * BURSTS
	var dice := RandomNumberGenerator.new()
	dice.seed = 25
	var mouths := PackedVector4Array()
	for c: int in cracks.size():
		var row: Array = cracks[c]
		var high: float = row[1]
		var size: float = row[2]
		var turn := asin(float(row[0]) / P86Scene.TURN)
		var out := Vector3(sin(turn), 0, cos(turn))
		var mouth := Vector3(P86Scene.MIDDLE.x, high, P86Scene.MIDDLE.y) + out * (P86Scene.TURN - 3.5 - 0.1 * high)
		var light := to_global(mouth + out * 0.5 * size + Vector3.UP * 0.4 * size)
		mouths.append(Vector4(light.x, light.y, light.z, size))
		for i: int in BURSTS:
			var at := c * BURSTS + i
			many.set_instance_transform(at, Transform3D(Basis(Vector3.UP, turn), mouth - out * 0.55 * size + Vector3(out.z, 1.6, -out.x) * dice.randf_range(-0.16, 0.16) * size))
			many.set_instance_custom_data(at, Color(c * 2.3, float(i) / BURSTS, dice.randf(), size))
	many.custom_aabb = AABB(Vector3(-24, -1, 12), Vector3(20, 14, 9))
	var bursts := MultiMeshInstance3D.new()
	bursts.multimesh = many
	var paint := ShaderMaterial.new()
	paint.shader = JET
	paint.set_shader_parameter(&"flames", FLAMES)
	paint.render_priority = 1
	bursts.material_override = paint
	bursts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.night.add_child(bursts)
	FinaleGround.of(self).material_of("p86_terrace").set_shader_parameter(&"jets", mouths)


func _send_walkers() -> void:
	var paints: Array[ShaderMaterial] = []
	for stride: float in [1.0, 0.0]:
		var paint := ShaderMaterial.new()
		paint.shader = BURNING
		paint.set_shader_parameter(&"stride", stride)
		paints.append(paint)
	for i: int in WALKERS.size() / 2:
		var pair := {"moment": i * ROUND / 3.0, "depth": [0.75, 1.5, 1.05][i], "z": [-0.4, 2.0, -2.0][i]}
		for k: int in 2:
			var how: Array = WALKERS[i * 2 + k]
			var walker := FinaleFigures.one(how[0], paints[0])
			walker.scale = Vector3.ONE * float(how[1])
			walker.set_instance_shader_parameter(&"moment", i * 2.1 + k * 1.3)
			var holder := FinaleFigures.one("p86_embrace_a" if k == 0 else "p86_embrace_b", paints[1])
			for node: MeshInstance3D in [walker, holder]:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_sheets.add_child(node)
			pair["walk%d" % k] = walker
			pair["hold%d" % k] = holder
		_pairs.append(pair)
	_watcher = FinaleFigures.one("p86_look_out", paints[1])
	_watcher.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheets.add_child(_watcher)


## Each two come toward one another, embrace without a pause, and go on.
func _walk(at: Vector3) -> void:
	var middle := P86Scene.arc(FRONT)
	for pair: Dictionary in _pairs:
		var t := fposmod(_time + float(pair.moment), ROUND)
		var meets := middle + float(pair.z)
		for k: int in 2:
			var way := 1.0 if k == 0 else -1.0
			var walker := pair["walk%d" % k] as MeshInstance3D
			var holder := pair["hold%d" % k] as MeshInstance3D
			var before := minf(t - 7.0, 0.0) * 0.62 - 0.24
			var after := maxf(t - 10.0, 0.0) * 0.62 + 0.24
			var past := t > 8.5
			walker.position = Vector3(-FRONT + float(pair.depth) + 0.12 * k + (0.25 * way if past else 0.0), 0.02, meets + way * (after if past else before))
			walker.rotation.y = 0.0 if way > 0.0 else PI
			holder.position = Vector3(-FRONT + float(pair.depth), 0.02, meets - way * 0.24)
			holder.rotation.y = 0.0 if way > 0.0 else PI
			var held := smoothstep(6.6, 7.4, t) * (1.0 - smoothstep(9.6, 10.4, t))
			walker.set_instance_shader_parameter(&"there", (1.0 - held) * smoothstep(0.0, 1.2, t) * smoothstep(ROUND, ROUND - 1.2, t))
			holder.set_instance_shader_parameter(&"there", held)
			walker.visible = held < 0.99
			holder.visible = held > 0.01
	# "Then towards me, as far as they could come, came certain of them."
	var close := closeness(at)
	var there := smoothstep(0.15, 0.6, close) if absf(at.x) > DEEP else 0.0
	_watcher.visible = there > 0.01
	_watcher.set_instance_shader_parameter(&"there", there)
	var across := clampf(at.z, middle - 2.0, middle + 2.0)
	_watcher.position = Vector3(-FRONT + 0.55, 0.02, lerpf(_watcher.position.z, across, 0.02))
	_watcher.rotation.y = -PI / 2.0
	# "And with my shadow did I make the flame appear more red."
	var along := middle + 1.2 + ACROSS / 2.0 - at.z
	for paint: ShaderMaterial in _fronts:
		paint.set_shader_parameter(&"shade", Vector3(along, 1.7, smoothstep(0.3, 0.75, close)))


func _blow_hall() -> void:
	_hall = pivot(Vector3.ZERO)
	var glass := ShaderMaterial.new()
	glass.shader = GLASS
	P86Scene.carved("p86_hall", glass, _hall)
	var floor_ := PlaneMesh.new()
	floor_.size = Vector2(10.4, 8.0)
	part(floor_, Vector3(0, 0.07, P86Scene.arc(0.0)), _hall).material_override = glass
	for x: float in [-DEEP - 0.1, DEEP + 0.1]: # Nothing outside is seen from here.
		var end := part(_sheet(9.0, 9.0, Vector2i(1, 1)), Vector3(x, 4.0, P86Scene.arc(x)), _hall)
		var light := ShaderMaterial.new()
		light.shader = GLASS
		light.set_shader_parameter(&"bright", 1.7)
		end.material_override = light
	var faint := ShaderMaterial.new()
	faint.shader = SOUL
	# They stand on its floor and lean back into the glass, and look at whoever goes by.
	for row: Array in SUNK:
		var x: float = row[1]
		var one := FinaleFigures.one("p86_" + String(row[0]), faint)
		one.position = Vector3(x, 0.07, P86Scene.arc(x) + float(row[2]))
		one.rotation.y = deg_to_rad(row[3])
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hall.add_child(one)
	for node: Node in FinaleGround.of(self).find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).material_override == FinaleGround.of(self).material_of("p86_terrace"):
			_terrace.append(node as MeshInstance3D)
	_hall.visible = false


## Nobody walks out of the side of the hall.
func _wall_in() -> void:
	for side: float in [-1.0, 1.0]:
		for row: Array in [[Vector3(0, 1.5, P86Scene.arc(0.0) + side * 2.15), Vector3(9.4, 3.0, 0.3), 0.0], [Vector3(-5.5, 1.5, P86Scene.arc(-5.5) + side * 2.85), Vector3(2.1, 3.0, 0.3), side * 0.7],
				[Vector3(5.5, 1.5, P86Scene.arc(5.5) + side * 2.85), Vector3(2.1, 3.0, 0.3), -side * 0.7]]:
			var solid := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = row[1]
			solid.shape = shape
			solid.position = row[0]
			solid.rotation.y = row[2]
			add_child(solid)
