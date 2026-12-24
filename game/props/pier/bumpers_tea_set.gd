class_name PierBumpersTeaSet
extends Prop
## Tea for two on one of the little tables: a pot that is never empty, and cups to
## pick up, fill and drink from. The origin is on the tabletop.

const CUP := 0.056
const HOLDS := 4 # Sips.
const CUP_ID := &"pier_teacup"

@export var pattern := 0
## A place laid for one, with tea that is still warm.
@export var warm := false

var cups: Array[Interactable] = []

var _spots: Array[Node3D] = []
var _pot: Node3D
var _pour: Interactable


func _ready() -> void:
	remember()
	var kind := pattern as PierBumpersChina.Pattern
	if not warm:
		_pot = pivot(Vector3(0.02, 0.004, -0.02))
		_pot.rotation.y = 0.5 + pattern
		PierBumpersChina.show(PierBumpersChina.pot(0.092), kind, 0.3 + pattern * 0.2, _pot, 0.7)
		var top := PierBumpersChina.show(PierBumpersChina.lid(0.092), kind, 0.0, _pot, 0.0)
		top.position.y = 0.1265
		_pour = handle("Pour some tea", Vector3(0.26, 0.2, 0.26), Vector3(0.02, 0.1, -0.02), _fill)
	for at: Vector3 in [Vector3(0, 0, 0)] if warm else [Vector3(-0.19, 0, 0.1), Vector3(0.2, 0, -0.11)]:
		var spot := pivot(at)
		spot.rotation.y = 0.8 if at.x < 0.0 else -1.9
		PierBumpersChina.show(PierBumpersChina.saucer(0.072, 28), kind, 0.6, spot, 0.5)
		var item := _make_cup(pattern, HOLDS if warm else 0)
		item.position.y = 0.0025
		spot.add_child(item)
		_spots.append(spot)
		var use := handle("Pick up the cup", Vector3(0.17, 0.11, 0.17), Vector3(0, 0.05, 0), _touch.bind(spot), spot)
		cups.append(use)
	if warm:
		_steam()


func capture() -> Variant:
	var sips: Array[int] = []
	for spot: Node3D in _spots:
		var item := _on(spot)
		sips.append(int(item.data.sips) if item != null else -1)
	return sips


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), _spots.size()):
		var sips := int(state[i])
		var item := _on(_spots[i])
		if warm: # It is always poured again.
			sips = HOLDS
		if item != null:
			_set_sips(item, maxi(sips, 0)) # A cup carried off is back too, empty.


static func _make_cup(kind: int, sips: int) -> Held:
	var item := Held.new(CUP_ID, "Teacup", Vector3(0.1, 0.05, 0.1))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.15, 2.3, 0)), Vector3(0.17, -0.2, -0.42))
	PierBumpersChina.show(PierBumpersChina.cup(CUP), kind as PierBumpersChina.Pattern, kind * 0.31, item, 0.8)
	var tea := MeshInstance3D.new()
	tea.name = "Tea"
	tea.mesh = Blocks.cylinder_mesh(Vector3(0.078, 0.0015, 0.078), "#4a2410 r0.08")
	tea.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	item.add_child(tea)
	item.data = {"sips": 0, "kind": kind}
	item.on_use = func(player: Player) -> void: _sip(item, player)
	_set_sips(item, sips)
	return item


static func _set_sips(item: Held, sips: int) -> void:
	item.data.sips = sips
	var tea := item.get_node(^"Tea") as Node3D
	tea.visible = sips > 0
	tea.position.y = CUP * (0.3 + 0.45 * sips / HOLDS)
	var wide := 0.82 + 0.18 * sips / HOLDS
	tea.scale = Vector3(wide, 1, wide)
	item.title = "Cup of tea" if sips > 0 else "Teacup"
	item.verb = "Sip" if sips > 0 else ""


static func _sip(item: Held, player: Player) -> void:
	if int(item.data.sips) <= 0:
		return
	_set_sips(item, int(item.data.sips) - 1)
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -14.0, randf_range(0.95, 1.1))
	if item.data.get("warm", false) and not item.data.has("tasted"):
		Captions.say(item, "Still warm. Two sugars.")
	elif not item.data.has("tasted"):
		Captions.say(item, "Stone cold. Very strong.")
	item.data["tasted"] = true
	Hands.of(player).describe()


func _on(spot: Node3D) -> Held:
	for node: Node in spot.get_children():
		if node is Held:
			return node as Held
	return null


func _touch(player: Player, spot: Node3D) -> void:
	var hands := Hands.of(player)
	var item := _on(spot)
	if item != null:
		spot.remove_child(item)
		if warm:
			item.data["warm"] = true
		hands.take(item)
		sound("pier_bumpers_clink", spot.position, -12.0, 1.1)
	elif hands.item != null and hands.item.id == CUP_ID:
		var back := hands.give()
		spot.add_child(back)
		back.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.0025, 0))
		sound("pier_bumpers_clink", spot.position, -8.0)
	_label(spot)



## An empty saucer only offers to take a cup.
func _label(spot: Node3D) -> void:
	cups[_spots.find(spot)].prompt = "Pick up the cup" if _on(spot) != null else "Put a cup back"


## Fills the cup in the player's hands, or else the first empty one on the table.
func _fill(player: Player) -> void:
	var item := Hands.of(player).item
	if item == null or item.id != CUP_ID:
		item = null
		for spot: Node3D in _spots:
			var found := _on(spot)
			if found != null and (item == null or int(found.data.sips) < int(item.data.sips)):
				item = found
	if item == null or int(item.data.sips) == HOLDS:
		sound("pier_bumpers_clink", _pot.position, -12.0, 0.8)
		return
	_pour.enabled = false
	sound("pier_bumpers_pour", _pot.position, -6.0)
	var toward := to_local(item.global_position) - _pot.position
	var way := atan2(-toward.z, toward.x)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_pot, "rotation", Vector3(0, way, -0.42), 0.35)
	tween.parallel().tween_property(_pot, "position:y", 0.09, 0.35)
	tween.tween_callback(func() -> void:
		if is_instance_valid(item):
			item.data.erase("tasted")
			item.data.erase("warm")
			_set_sips(item, HOLDS)
			Hands.of(player).describe()).set_delay(0.8)
	tween.tween_property(_pot, "rotation", Vector3(0, way, 0), 0.4).set_delay(0.4)
	tween.parallel().tween_property(_pot, "position:y", 0.004, 0.4).set_delay(0.4)
	tween.tween_callback(func() -> void: _pour.enabled = true)


func _steam() -> void:
	var puff := QuadMesh.new()
	puff.size = Vector2(0.05, 0.05)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(1, 1, 1, 0.16))
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	paint.albedo_texture = soft
	puff.material = paint
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3.UP
	way.spread = 12.0
	way.initial_velocity_min = 0.03
	way.initial_velocity_max = 0.07
	way.gravity = Vector3(0, 0.02, 0)
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = 0.015
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	way.color_ramp = fade
	var steam := GPUParticles3D.new()
	steam.amount = 8
	steam.lifetime = 2.2
	steam.process_material = way
	steam.draw_pass_1 = puff
	steam.position = Vector3(0, 0.05, 0)
	steam.visibility_range_end = 8.0
	add_child(steam)
	(_on(_spots[0]) as Node).tree_exited.connect(func() -> void: steam.emitting = false)
