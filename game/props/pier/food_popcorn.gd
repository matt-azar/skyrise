class_name PierFoodPopcorn
extends Prop
## A wagon with a kettle. Light it, let the corn pop, tip it out, then scoop a bag and butter it.

const HEAP := 190 # Pieces drawn in the case when it is full.
const FLOOR := 70 # The most that can lie on the ground.
const BAGFUL := 46
const HEATING := 4.0
const POPPING := 12.0
const KETTLE := Vector3(-0.36, 1.4, 0)
const BAG := Vector3(0.24, 0.96, 0.5)
const PUMP := Vector3(0.6, 1.132, 0.5)

var heap := 150
var spilled := 22
var popped := 0.0 # How full the kettle is, 0 to 1.
var in_bag := 0
var butter := 0

var _heat := -1.0 # Seconds since the burner was lit.
var _handle: Interactable
var _station: PropStation
var _kettle: Node3D
var _lid: Node3D
var _flame: Node3D
var _corn: MultiMeshInstance3D
var _mound: Node3D
var _ground: MultiMeshInstance3D
var _in_kettle: MultiMeshInstance3D
var _hopping: CPUParticles3D
var _bag: Node3D
var _bag_corn: MultiMeshInstance3D
var _scoop: Node3D
var _scoop_corn: MultiMeshInstance3D
var _plunger: Node3D
var _squirt: Node3D
var _burner: AudioStreamPlayer3D
var _next_pop := 0.0
var _scooping := -1.0
var _loaded := false

static var _piece: Mesh


func _ready() -> void:
	remember()
	if _piece == null:
		_piece = PierFood.kernel()
		var paint := (_piece.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		paint.backlight_enabled = true
		paint.backlight = Color(0.35, 0.3, 0.2)
		_piece.surface_set_material(0, paint)
	_make_kettle()
	_mound = part(Shapes.lathe(PackedVector2Array([Vector2(1, 0), Vector2(0.85, 0.35), Vector2(0.55, 0.75), Vector2(0.2, 0.97), Vector2(0, 1)]), _heap_paint(), 28), Vector3(0.22, 0.985, 0))
	_corn = PierFood.many(_piece, HEAP, self)
	_ground = PierFood.many(_piece, FLOOR, self)
	for i: int in FLOOR:
		var out := 0.12 + 0.75 * fposmod(i * 0.7548777, 1.0)
		var at := Vector3(0.25 + cos(i * 2.39996) * out, 0.006, 0.72 + sin(i * 2.39996) * out * 0.55)
		_ground.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i * 1.3, i * 2.1, i)).scaled(Vector3.ONE * 1.2), at))
		_ground.multimesh.set_instance_color(i, PierFood.corn(i).darkened(0.15 if i < 22 else 0.0))
	_hopping = CPUParticles3D.new()
	_hopping.mesh = _piece
	_hopping.emitting = false
	_hopping.amount = 22
	_hopping.lifetime = 0.6
	_hopping.gravity = Vector3(0, -6, 0)
	_hopping.angular_velocity_max = 400.0
	_hopping.particle_flag_rotate_y = true
	_hopping.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hopping)
	_scoop = pivot(Vector3(0.5, 1.12, 0.12))
	var scoop := BowlingAssembly.new()
	for side: float in [-0.035, 0.035]:
		scoop.box(Vector3(0.002, 0.045, 0.1), Vector3(side, 0.022, 0), PierFood.STEEL)
	scoop.box(Vector3(0.07, 0.002, 0.1), Vector3.ZERO, PierFood.STEEL)
	scoop.box(Vector3(0.07, 0.045, 0.002), Vector3(0, 0.022, 0.05), PierFood.STEEL)
	scoop.tube([Vector3(0, 0.03, 0.05), Vector3(0, 0.05, 0.1), Vector3(0, 0.055, 0.17)], 0.009, "#7d7264 r0.9")
	part(scoop.build(), Vector3.ZERO, _scoop)
	_scoop_corn = PierFood.many(_piece, 12, _scoop)
	for i: int in 12:
		_scoop_corn.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i, i * 2.0, i * 3.0)).scaled(Vector3.ONE * 1.3), Vector3(0.022 * (i % 3 - 1), 0.012 + 0.014 * (i / 6), 0.024 * (i % 4 - 1.5))))
		_scoop_corn.multimesh.set_instance_color(i, PierFood.corn(i))
	_scoop_corn.hide()
	_scoop.rotation = Vector3(0.35, 0.5, 0)
	# The butter pump's plunger
	_plunger = pivot(PUMP)
	var pump := BowlingAssembly.new()
	pump.cylinder(0.008, 0.09, Vector3(0, 0.045, 0), PierFood.STEEL)
	pump.rounded(Vector3(0.06, 0.02, 0.05), 0.008, Vector3(0, 0.095, 0), "#1d1b19 r0.4 m0.65")
	pump.tube([Vector3(0, 0.07, 0), Vector3(-0.1, 0.085, 0), Vector3(-0.17, 0.075, 0), Vector3(-0.185, 0.05, 0)], 0.007, PierFood.STEEL)
	part(pump.build(), Vector3.ZERO, _plunger)
	_squirt = cylinder(0.004, 0.09, Vector3(0.415, 1.115, 0.5), "#e0b040 r0.3")
	_squirt.hide()
	_burner = loop("loop_pier_food_kettle", KETTLE, -12.0, 9.0)
	_handle = handle("", Vector3(0.5, 0.62, 0.05), Vector3(-0.38, 1.32, 0.42), _use_kettle)
	_station = station("", "", Vector3(0.6, 0.42, 0.34), Vector3(0.36, 1.18, 0.46), Vector3(0.36, 1.66, 1.02), Vector3(0.36, 1.08, 0.3))
	_station.began.connect(_start_bag)
	_station.finished.connect(_take_bag)
	_station.pressed.connect(_on_pressed)
	_show()
	set_process(false)


static func _heap_paint() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/pier/food_heap.gdshader")
	return paint


func _make_kettle() -> void:
	_flame = part(Shapes.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.062, 0.018), Vector2(0.05, 0.045), Vector2(0.044, 0.016), Vector2(0, 0.004)]), Blocks.material("#3f74e0 g0.7 a0.4")), Vector3(-0.36, 1.075, 0))
	_flame.hide()
	_kettle = pivot(KETTLE)
	var pot := BowlingAssembly.new()
	pot.lathe([Vector2(0, -0.13), Vector2(0.09, -0.13), Vector2(0.115, -0.1), Vector2(0.12, 0.05), Vector2(0.126, 0.056), Vector2(0.126, 0.062), Vector2(0.115, 0.062), Vector2(0.11, -0.09), Vector2(0, -0.118)], Vector3.ZERO, "#a9835a r0.4 m0.65", Vector3.ZERO, 28)
	pot.cylinder(0.009, 0.34, Vector3.ZERO, PierFood.STEEL, Vector3(90, 0, 0), 10)
	pot.tube([Vector3(-0.11, 0.0, 0.05), Vector3(-0.16, 0.05, 0.05), Vector3(-0.2, 0.05, 0.05)], 0.009, "#1d1b19 r0.4 m0.65")
	part(pot.build(), Vector3.ZERO, _kettle)
	_in_kettle = PierFood.many(_piece, 40, _kettle)
	for i: int in 40:
		var out := 0.1 * sqrt(fposmod(i * 0.7548777, 1.0))
		_in_kettle.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i, i * 2.0, i * 3.0)).scaled(Vector3.ONE * 1.4), Vector3(cos(i * 2.4) * out, 0, sin(i * 2.4) * out)))
		_in_kettle.multimesh.set_instance_color(i, PierFood.corn(i))
	_lid = pivot(Vector3(-0.12, 0.064, 0), _kettle)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.126, 0), Vector2(0.126, 0.005), Vector2(0.04, 0.024), Vector2(0.016, 0.026), Vector2(0.016, 0.05), Vector2(0, 0.052)]), Blocks.material("#9b9c96 r0.4 m0.65")), Vector3(0.12, 0, 0), _lid)


func capture() -> Variant:
	return [heap, spilled]


func restore(state: Variant) -> void:
	heap = int(state[0])
	spilled = int(state[1])
	_show()


func is_popping() -> bool:
	return _heat >= 0.0


func _show() -> void:
	var share := float(heap) / HEAP
	_mound.visible = heap > 12
	_mound.scale = Vector3(0.30 + 0.12 * share, 0.05 + 0.17 * share, 0.22 + 0.1 * share)
	_corn.multimesh.visible_instance_count = heap
	for i: int in heap: # On the mound's skin, thicker at the edges
		var out := sqrt(fposmod(i * 0.7548777, 1.0)) * 1.12
		var high := maxf(1.0 - pow(out, 2.2), 0.0) * _mound.scale.y if heap > 12 else 0.0
		var at := _mound.position + Vector3(cos(i * 2.39996) * out * _mound.scale.x, high + 0.008, sin(i * 2.39996) * out * _mound.scale.z)
		_corn.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i * 1.3, i * 2.1, i * 0.7)).scaled(Vector3.ONE * (1.6 + 0.35 * sin(i * 4.0))), at))
		_corn.multimesh.set_instance_color(i, PierFood.corn(i))
	_ground.multimesh.visible_instance_count = spilled
	_in_kettle.visible = popped > 0.05
	_in_kettle.position.y = -0.11 + 0.15 * popped
	_station.prompt = "Fill a bag" if heap >= 12 else "Out of popcorn. Light the kettle"
	_station.enabled = heap >= 12 or _station.in_use()
	if is_popping():
		_handle.prompt = "Put out the burner"
	else:
		_handle.prompt = "Tip the kettle out" if popped > 0.2 else "Pour in corn and light the kettle"


func _use_kettle(_player: Player) -> void:
	if is_popping():
		_put_out()
	elif popped > 0.2:
		_tip()
	else:
		popped = 0.0
		_heat = 0.0
		sound("pier_food_corn", KETTLE, -6.0)
		_burner.play()
		_flame.show()
		fact("pier_popcorn")
		set_process(true)
	_show()


func _put_out() -> void:
	_heat = -1.0
	_burner.stop()
	_flame.hide()
	_hopping.emitting = false
	create_tween().tween_property(_lid, "rotation:z", 0.0, 0.3)
	_show()


func _tip() -> void:
	var load_of := popped
	popped = 0.0
	_handle.enabled = false
	sound("pier_creak_2", KETTLE, -10.0)
	var tween := create_tween()
	tween.tween_property(_kettle, "rotation:z", -1.9, 0.9).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_lid, "rotation:z", 1.4, 0.7)
	tween.tween_callback(func() -> void:
		_hopping.position = KETTLE + Vector3(0.12, 0.02, 0)
		_hopping.direction = Vector3(1, -0.2, 0)
		_hopping.spread = 20.0
		_hopping.initial_velocity_min = 0.4
		_hopping.initial_velocity_max = 0.9
		_hopping.emitting = true
		_in_kettle.hide()
		sound("pier_food_scoop", Vector3(0.1, 1.2, 0), -5.0, 0.8))
	tween.tween_interval(0.9)
	tween.tween_callback(func() -> void:
		_hopping.emitting = false
		heap = mini(heap + int(90 * load_of), HEAP)
		_show())
	tween.tween_property(_kettle, "rotation:z", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_lid, "rotation:z", 0.0, 0.8)
	tween.tween_callback(func() -> void:
		_handle.enabled = true
		_show())


func _process(delta: float) -> void:
	if is_popping():
		_pop(delta)
	if _station.in_use():
		_scoop_up(delta)
	if not is_popping() and not _station.in_use():
		set_process(false)


func _pop(delta: float) -> void:
	_heat += delta
	_burner.volume_db = lerpf(-22.0, -11.0, clampf(_heat / HEATING, 0, 1))
	if _heat < HEATING:
		return
	var through := (_heat - HEATING) / POPPING
	if through >= 1.0:
		_put_out()
		Captions.say(self, "The popping has stopped.", 2.5)
		return
	var full := popped > 0.75
	if full and not _hopping.emitting: # Some of it jumps out by itself.
		_hopping.position = KETTLE + Vector3(0.05, 0.07, 0)
		_hopping.direction = Vector3(0.6, 1, 0)
		_hopping.spread = 40.0
		_hopping.initial_velocity_min = 0.5
		_hopping.initial_velocity_max = 1.0
		_hopping.emitting = true
	_lid.rotation.z = lerpf(_lid.rotation.z, popped * 0.55 + 0.06 * sin(_heat * 31.0), 1.0 - exp(-delta * 9.0))
	_next_pop -= delta
	if _next_pop <= 0.0: # Slow, then all at once, then slow
		var rush := sin(through * PI)
		_next_pop = randf_range(0.03, 0.09) + (1.0 - rush) * randf_range(0.05, 0.45)
		sound("pier_food_pop_%d" % (randi() % 3), KETTLE, randf_range(-15.0, -7.0), randf_range(0.8, 1.25))
		popped = minf(popped + 0.014, 1.0)
		if full and heap < HEAP and randf() < 0.3:
			heap += 1
		_show()


func _start_bag() -> void:
	in_bag = 0
	butter = 0
	_scooping = -1.0
	_bag = _paper_bag()
	_bag.position = BAG
	add_child(_bag)
	_bag_corn = _fill_of(_bag)
	_show_bag(_bag_corn, 0, 0)
	_station.say_hint("[Space]  Hold to scoop   [W]  Butter   [Esc]  Take the bag")
	sound("pier_food_paper", BAG, -8.0)
	set_process(true)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward") and not _squirt.visible and _scooping < 0.0:
		if in_bag == 0:
			_station.say_hint("Popcorn first, then butter.   [Space]  Hold to scoop")
			return
		butter = mini(butter + 1, 4)
		sound("pier_food_squirt", PUMP, -8.0, 0.8)
		var tween := create_tween()
		tween.tween_property(_plunger, "position:y", PUMP.y - 0.045, 0.18)
		tween.parallel().tween_property(_bag, "position:x", 0.415, 0.15)
		tween.tween_callback(_squirt.show)
		tween.tween_interval(0.35)
		tween.tween_callback(func() -> void:
			_squirt.hide()
			if _bag_corn != null:
				_show_bag(_bag_corn, in_bag, butter))
		tween.tween_property(_plunger, "position:y", PUMP.y, 0.25)
		tween.parallel().tween_property(_bag, "position:x", BAG.x, 0.25)


## One trip of the scoop takes most of a second: into the heap, up, and over the bag.
func _scoop_up(delta: float) -> void:
	if _scooping < 0.0:
		if not _station.is_held() or heap < 12 or _squirt.visible:
			return
		_scooping = 0.0
		_loaded = false
	var before := _scooping
	_scooping += delta / 0.8
	var rest := Vector3(0.5, 1.12, 0.12)
	var dig := Vector3(0.3, 1.06, 0.1)
	var over := _bag.position + Vector3(0.0, 0.25, 0.03)
	if _scooping < 0.4:
		_scoop.position = rest.lerp(dig, smoothstep(0.0, 0.4, _scooping))
	else:
		_scoop.position = dig.lerp(over, smoothstep(0.4, 0.75, _scooping))
	_scoop.rotation = Vector3(0.35 - 1.3 * smoothstep(0.72, 0.95, _scooping), 0.5 * (1.0 - smoothstep(0.4, 0.75, _scooping)), 0)
	if before < 0.4 and _scooping >= 0.4:
		_loaded = true
		_scoop_corn.show()
		sound("pier_food_scoop", dig, -9.0, randf_range(0.9, 1.15))
	if before < 0.9 and _scooping >= 0.9 and _loaded:
		_loaded = false
		_scoop_corn.hide()
		heap = maxi(heap - 9, 0)
		var room := BAGFUL + 10 - in_bag
		in_bag += mini(12, room)
		if room < 12: # Over the top
			spilled = mini(spilled + 12 - room, FLOOR)
			sound("pier_food_corn", BAG + Vector3.DOWN * 0.8, -16.0, 1.4)
			_station.say_hint("It won't hold any more.   [W]  Butter   [Esc]  Take the bag")
		_show_bag(_bag_corn, in_bag, butter)
		_show()
	if _scooping >= 1.0:
		_scooping = -1.0
		_scoop.position = rest
		_scoop.rotation = Vector3(0.35, 0.5, 0)


func _take_bag() -> void:
	_scoop.position = Vector3(0.5, 1.12, 0.12)
	_scoop.rotation = Vector3(0.35, 0.5, 0)
	_scoop_corn.hide()
	_scooping = -1.0
	_bag.queue_free()
	_bag = null
	_bag_corn = null
	_show()
	if in_bag > 0 and is_inside_tree():
		Hands.of(get_tree().get_first_node_in_group(&"player") as Player).take(serve(in_bag, butter))
		if butter >= 4:
			Captions.say(self, "There is more butter than popcorn.", 3.0)


## A bag of popcorn to carry. Butter goes from 0 to 4 squirts.
static func serve(count: int, squirts: int) -> Held:
	var held := Held.new(&"popcorn", "Buttered popcorn" if squirts > 0 else "Popcorn", Vector3(0.11, 0.2, 0.08))
	held.add_child(_paper_bag())
	var corn := _fill_of(held)
	_show_bag(corn, count, squirts)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0.3, 0)), Vector3(0.2, -0.34, -0.45))
	held.mass = 0.1
	var bites := clampi(ceili(count / 6.0), 1, 10)
	PierFood.edible(held, "Eat a handful", bites, "pier_food_munch", func(left: int) -> void:
		_show_bag(corn, count * left / bites, squirts), func(player: Player) -> void:
		_show_bag(corn, 0, 0)
		held.title = "Empty popcorn bag"
		Captions.say(player, "Only unpopped kernels are left.", 2.5))
	return held


static func _fill_of(bag: Node3D) -> MultiMeshInstance3D:
	return PierFood.many(_piece, BAGFUL + 10, bag)


static func _show_bag(corn: MultiMeshInstance3D, count: int, squirts: int) -> void:
	corn.multimesh.visible_instance_count = mini(count, 24 + count / 2)
	var level := 0.03 + 0.135 * minf(count / 46.0, 1.0)
	for i: int in corn.multimesh.visible_instance_count:
		var out := sqrt(fposmod(i * 0.7548777, 1.0))
		var up := maxf(count - 40.0, 0.0) * 0.0022 * (1.0 - out)
		var at := Vector3(cos(i * 2.39996) * out * 0.043, level + up + 0.006 * (i % 3), sin(i * 2.39996) * out * 0.028)
		corn.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i * 1.3, i * 2.1, i)).scaled(Vector3.ONE * 1.6), at))
		corn.multimesh.set_instance_color(i, PierFood.corn(i, squirts * 0.24 * float((i * 5) % 7 > 1)))


## A striped bag with a pinked edge, open at the top.
static func _paper_bag() -> MeshInstance3D:
	var made := BowlingAssembly.new()
	var tall := 0.17
	for face: Array in [[0.1, 0.034, 0.0], [0.1, 0.034, 180.0], [0.068, 0.05, 90.0], [0.068, 0.05, -90.0]]:
		var wide: float = face[0]
		var basis := Basis(Vector3.UP, deg_to_rad(float(face[2])))
		var outline := PackedVector2Array([Vector2(-wide / 2, 0), Vector2(wide / 2, 0)])
		var teeth := roundi(wide / 0.0125)
		for i: int in teeth + 1:
			outline.append(Vector2(wide / 2 - wide * i / teeth, tall))
			if i < teeth:
				outline.append(Vector2(wide / 2 - wide * (i + 0.5) / teeth, tall - 0.007))
		made.prism(outline, 0.0008, basis * Vector3(0, 0, float(face[1])), PierFood.PAPER, Vector3(0, float(face[2]), 0))
		for i: int in range(1, roundi(wide / 0.025), 2):
			made.box(Vector3(0.0125, tall - 0.008, 0.0004), basis * Vector3(-wide / 2 + 0.025 * i + (0.0 if wide > 0.09 else 0.009), (tall - 0.008) / 2, float(face[1]) + 0.0007), PierFood.CORAL, Vector3(0, float(face[2]), 0))
	made.box(Vector3(0.098, 0.001, 0.066), Vector3(0, 0.001, 0), PierFood.PAPER)
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node
