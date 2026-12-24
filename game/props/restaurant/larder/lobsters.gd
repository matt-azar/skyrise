class_name RestLarderLobsters
extends Prop
## The lobster tank. Four lobsters walk about in it with ribbons on their claws. They
## have names, they can be fed, and nobody cooks them. One can leave by a small brass
## door and a pipe that goes up to the aquarium. The slate is put right later, unseen.

const WATER := AABB(Vector3(-0.93, 0.72, -0.29), Vector3(2.06, 0.42, 0.54))
const NAMES: Array[String] = ["Auguste", "Blanche", "Cyrus", "Odette"]
const HABITS: Array[String] = ["likes mussels", "left-handed", "has been here before", "counts the visitors"]
const SHELLS: Array[String] = ["#1d3a5c", "#4a2f24", "#26443c", "#5a2622"]
const WET := preload("res://game/props/aquarium/wet.gdshader")
const DOORWAY := Vector2(-0.8, -0.05)
const REACH := 0.21 ## Half a lobster, near enough.

## One of them. Positions are x and z in the tank.
class Lobster:
	var id := 0
	var node: MeshInstance3D
	var skin: ShaderMaterial
	var at := Vector2.ZERO
	var goal := Vector2.ZERO
	var heading := 0.0
	var walked := 0.0
	var wait := 0.0
	var leaving := false

var lobsters: Array[Lobster] = []
var freed := -1
var fed := 0
var slate_knows := false

var _water: Array[ShaderMaterial] = []
var _mussel: MeshInstance3D
var _mussel_at := Vector3.ZERO
var _door: Node3D
var _lever: Node3D
var _slate: Label3D
var _near_enough := true


func _ready() -> void:
	remember()
	_build_tank()
	await FloorManager.breathe(self)
	for i: int in NAMES.size():
		_add_lobster(i)
		await FloorManager.breathe(self)
	_build_door()
	var plate := pivot(Vector3(0.98, 1.2, 0.29))
	lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.07, 0.014), Vector2(0.068, 0.016), Vector2(0.038, 0.005), Vector2(0, 0.004)], Vector3.ZERO, "#efeadd r0.22", plate)
	for i: int in 7:
		var shell := part(Shapes.sphere(Vector3(0.036, 0.013, 0.019), Blocks.material("#1f2433 r0.25")), Vector3(cos(i * 2.4) * 0.032 * sqrt(i / 7.0), 0.012 + 0.002 * i, sin(i * 2.4) * 0.032 * sqrt(i / 7.0)), plate)
		shell.rotation.y = i * 1.7
	handle("Drop in a mussel", Vector3(0.18, 0.12, 0.16), Vector3(0.98, 1.23, 0.29), func(_player: Player) -> void: feed())
	handle("Tap the glass", Vector3(1.3, 0.3, 0.04), Vector3(-0.05, 0.95, 0.3), func(_player: Player) -> void:
		sound("aquarium_knock", Vector3(0, 0.95, 0.3), -12.0)
		Captions.say(self, _who_looks()))
	_mussel = part(Shapes.sphere(Vector3(0.036, 0.013, 0.019), _wet({"color": Color("2c3350")})), Vector3.ZERO)
	_mussel.hide()
	_build_slate()
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = WATER
	seen.screen_entered.connect(func() -> void: set_process(true))
	seen.screen_exited.connect(func() -> void: set_process(false))
	add_child(seen)
	_show()
	Blocks.light_from_probes(self)


# --- Building


## Underwater paint that knows where this tank's water is.
func _wet(values: Dictionary, shader: Shader = WET) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	var here := global_transform * WATER
	made.set_shader_parameter(&"box_min", here.position)
	made.set_shader_parameter(&"box_max", here.end)
	made.set_shader_parameter(&"hollow_min", Vector3.UP * 9000.0)
	made.set_shader_parameter(&"hollow_max", Vector3.UP * 9000.0)
	made.set_shader_parameter(&"water_color", Color("3f9a94"))
	made.set_shader_parameter(&"murk", 0.42)
	made.set_shader_parameter(&"light_color", Color("eafff6"))
	made.set_shader_parameter(&"light_power", 0.85)
	made.set_shader_parameter(&"caustics", 0.55)
	for key: String in values:
		made.set_shader_parameter(key, values[key])
	_water.append(made)
	return made


func _wall(size: Vector3, at: Vector3, paint: ShaderMaterial) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = paint
	part(mesh, at)


func _build_tank() -> void:
	var middle := WATER.get_center()
	var tile := _wet({"color": Color("2f6a68"), "speckle": 0.35})
	_wall(Vector3(WATER.size.x, WATER.size.y, 0.01), Vector3(middle.x, middle.y, WATER.position.z - 0.004), tile)
	_wall(Vector3(0.01, WATER.size.y, WATER.size.z), Vector3(WATER.position.x - 0.004, middle.y, middle.z), _wet({"color": Color("a07a3c")}))
	_wall(Vector3(0.01, WATER.size.y, WATER.size.z), Vector3(WATER.end.x + 0.004, middle.y, middle.z), tile)
	_wall(Vector3(WATER.size.x, 0.01, WATER.size.z), Vector3(middle.x, WATER.position.y, middle.z), _wet({"color": Color("cdbb90"), "speckle": 0.7}))
	var rocks := RestLarderMold.new()
	for one: Array in [[-0.55, -0.2, 0.16], [-0.4, -0.23, 0.1], [0.32, -0.22, 0.13], [0.86, -0.18, 0.2], [0.68, -0.24, 0.12], [1.02, 0.06, 0.09]]:
		var size: float = one[2]
		var k := size * 100.0
		rocks.grid(8, 13, Transform3D(Basis.IDENTITY, Vector3(one[0], WATER.position.y, one[1])), func(i: int, j: int) -> Vector3:
				var up := (1.0 - i / 7.0) * PI / 2.0
				var a := TAU * (j % 12) / 12.0
				var r := size * (0.8 + 0.2 * sin(a * 2.0 + k) + 0.12 * sin(a * 5.0 + up * 4.0 + k))
				return Vector3(cos(a) * sin(up) * r, cos(up) * r * 0.75, sin(a) * sin(up) * r * 0.8), func(i: int, _j: int) -> Color:
				return Color("3f4038").lerp(Color("5f5d48"), 1.0 - i / 7.0))
	part(rocks.mesh(_wet({"color": Color.WHITE, "speckle": 0.8})), Vector3.ZERO)
	var weed := RestLarderMold.new()
	for i: int in 26:
		var at := Vector3([-0.62, 0.42, 0.95][i % 3] + 0.07 * sin(i * 4.1), WATER.position.y, -0.22 + 0.05 * cos(i * 2.7))
		var tall := 0.16 + 0.17 * fposmod(i * 0.618, 1.0)
		var path := PackedVector3Array()
		for k: int in 6:
			path.append(at + Vector3(0.018 * sin(k * 1.1 + i), tall * k / 5.0, 0.014 * cos(k * 1.4 + i)))
		weed.add(Shapes.tube(path, 0.004, null, 4), Transform3D.IDENTITY, Color("4c7038").lerp(Color("7c6a2c"), fposmod(i * 0.37, 1.0)))
	for i: int in weed.points.size(): # Loose at the top.
		weed.colors[i].a = clampf((weed.points[i].y - WATER.position.y) / 0.33, 0.0, 1.0)
	part(weed.mesh(_wet({"color": Color.WHITE, "sway": 0.035})), Vector3.ZERO)
	var pane := ShaderMaterial.new()
	pane.shader = preload("res://game/props/aquarium/pane.gdshader")
	var glass := QuadMesh.new()
	glass.size = Vector2(WATER.size.x, WATER.size.y + 0.05)
	glass.material = pane
	part(glass, Vector3(middle.x, middle.y + 0.02, WATER.end.z + 0.012))
	var top := PlaneMesh.new()
	top.size = Vector2(WATER.size.x, WATER.size.z)
	var shine := ShaderMaterial.new()
	shine.shader = preload("res://game/props/restaurant/larder/water_top.gdshader")
	top.material = shine
	part(top, Vector3(middle.x, WATER.end.y - 0.001, middle.z))
	var bubbles := CPUParticles3D.new()
	var bead := SphereMesh.new()
	bead.radius = 0.0035
	bead.height = 0.007
	bead.radial_segments = 6
	bead.rings = 3
	bead.material = Blocks.material("#cfeee6 r0.05 a0.5")
	bubbles.mesh = bead
	bubbles.amount = 14
	bubbles.lifetime = 2.2
	bubbles.position = Vector3(0.55, WATER.position.y + 0.04, -0.2)
	bubbles.direction = Vector3.UP
	bubbles.spread = 6.0
	bubbles.gravity = Vector3.ZERO
	bubbles.initial_velocity_min = 0.13
	bubbles.initial_velocity_max = 0.165
	bubbles.scale_amount_min = 0.5
	bubbles.scale_amount_max = 1.5
	add_child(bubbles)


func _add_lobster(i: int) -> void:
	var one := Lobster.new()
	one.id = i
	one.skin = _wet({}, preload("res://game/props/restaurant/larder/lobster.gdshader"))
	one.node = part(_body(Color(SHELLS[i])), Vector3.ZERO)
	(one.node.mesh as ArrayMesh).surface_set_material(0, one.skin)
	one.node.scale = Vector3.ONE * (0.88 + 0.08 * (i % 3))
	one.at = Vector2(-0.55 + i * 0.44, 0.06 + 0.06 * (i % 2))
	one.goal = one.at
	one.heading = i * 2.2
	one.wait = 2.0 + i * 3.0
	lobsters.append(one)
	_place(one)


## It faces +X. See lobster.gdshader for what the spots mean.
func _body(shell: Color) -> ArrayMesh:
	var mold := RestLarderMold.new()
	var pale := shell.lerp(Color("d08a50"), 0.45)
	var blob := func(size: Vector3, at: Vector3, color: Color, turn := 0.0, sides := 12) -> void:
		mold.add(Shapes.sphere(size, null, sides), Transform3D(Basis(Vector3.UP, turn), at), color)
	blob.call(Vector3(0.125, 0.05, 0.054), Vector3(0.045, 0.034, 0), shell, 0.0, 16)
	blob.call(Vector3(0.05, 0.012, 0.012), Vector3(0.11, 0.045, 0), shell)
	for side: float in [-1.0, 1.0]:
		blob.call(Vector3(0.009, 0.009, 0.009), Vector3(0.103, 0.049, side * 0.013), Color("0a0a0c"), 0.0, 6)
	for k: int in 6: # The tail, in rings.
		blob.call(Vector3(0.029, 0.041 - 0.003 * k, 0.05 - 0.0035 * k), Vector3(-0.018 - 0.0175 * k, 0.03 - 0.0018 * k, 0), shell.lightened(0.05 * (k % 2)))
	for k: int in 5:
		var turn := (k - 2) * 0.42
		blob.call(Vector3(0.05, 0.006, 0.023), Vector3(-0.122, 0.018, 0) + Vector3(-0.024 * cos(turn), 0, 0.03 * sin(turn)), pale, turn)
	for side: float in [-1.0, 1.0]:
		mold.add(Shapes.tube(PackedVector3Array([Vector3(0.08, 0.026, side * 0.02), Vector3(0.1, 0.03, side * 0.052), Vector3(0.135, 0.024, side * 0.064)]), 0.0085, null, 7), Transform3D.IDENTITY, shell)
		var big := 1.0 if side > 0.0 else 0.88 # One claw is always larger.
		blob.call(Vector3(0.095, 0.027, 0.045) * big, Vector3(0.178, 0.024, side * 0.06), shell)
		blob.call(Vector3(0.06, 0.02, 0.017) * big, Vector3(0.196, 0.024, side * 0.037), pale, side * 0.18)
		_ribbon(mold, Vector3(0.196, 0.024, side * 0.052), big)
		for k: int in 4:
			var x := 0.066 - 0.021 * k
			var lean := 0.02 - 0.014 * k
			var from := mold.points.size()
			mold.add(Shapes.tube(PackedVector3Array([Vector3(x, 0.022, side * 0.018), Vector3(x + lean * 0.6, 0.036, side * 0.05), Vector3(x + lean, 0.02, side * 0.07), Vector3(x + lean * 1.2, 0.001, side * 0.079)]), 0.0036, null, 5), Transform3D.IDENTITY, pale, Vector2(1 + k + (4 if side > 0.0 else 0), 0))
			for i: int in range(from, mold.points.size()):
				mold.spots[i].y = clampf((absf(mold.points[i].z) - 0.02) / 0.055, 0.0, 1.0)
		var start := mold.points.size()
		mold.add(Shapes.tube(PackedVector3Array([Vector3(0.105, 0.042, side * 0.008), Vector3(0.14, 0.075, side * 0.022), Vector3(0.19, 0.105, side * 0.055), Vector3(0.225, 0.118, side * 0.1)]), 0.0014, null, 4), Transform3D.IDENTITY, pale, Vector2(9.0 if side < 0.0 else 9.4, 0))
		for i: int in range(start, mold.points.size()):
			mold.spots[i].y = clampf((mold.points[i].x - 0.105) / 0.12, 0.0, 1.0)
	return mold.mesh(null)


func _ribbon(mold: RestLarderMold, at: Vector3, big: float) -> void:
	var peacock := Color("1fa0a4")
	var ring := PackedVector3Array()
	for i: int in 13:
		var a := TAU * i / 12.0
		ring.append(at + Vector3(0, sin(a) * 0.0165, cos(a) * 0.031) * big)
	mold.add(Shapes.tube(ring, 0.0036, null, 5), Transform3D.IDENTITY, peacock)
	for side: float in [-1.0, 1.0]:
		mold.add(Shapes.sphere(Vector3(0.024, 0.01, 0.015), null, 8), Transform3D(Basis(Vector3.UP, side * 0.35), at + Vector3(side * 0.013, 0.02, 0)), peacock.lightened(0.12))
		mold.add(Shapes.tube(PackedVector3Array([at + Vector3(0, 0.02, 0), at + Vector3(side * 0.012, 0.016, 0.014), at + Vector3(side * 0.018, 0.006, 0.028)]), 0.0024, null, 4), Transform3D.IDENTITY, peacock)
	mold.add(Shapes.sphere(Vector3.ONE * 0.008, null, 6), Transform3D(Basis.IDENTITY, at + Vector3(0, 0.021, 0)), peacock)


func _build_door() -> void:
	var hole := _wet({"color": Color("0b1414")})
	_wall(Vector3(0.004, 0.13, 0.17), Vector3(WATER.position.x + 0.004, WATER.position.y + 0.075, -0.05), hole)
	_door = pivot(Vector3(WATER.position.x + 0.01, WATER.position.y + 0.075, 0.04))
	var leaf := BoxMesh.new()
	leaf.size = Vector3(0.006, 0.135, 0.18)
	leaf.material = _wet({"color": Color("d9a648"), "shine_color": Color("2a1c08")})
	part(leaf, Vector3(0, 0, -0.09), _door)
	# Outside, on the brass casing: a sign, an arrow up the pipe and a lever.
	var front := 0.312
	box(Vector3(0.22, 0.13, 0.004), Vector3(-1.075, 1.06, front), "#14565c r0.4")
	words("TO THE\nAQUARIUM", 0.026, Vector3(-1.075, 1.035, front + 0.004), Color("f0dfae"), "deco").line_spacing = -6.0
	part(Shapes.prism(PackedVector2Array([Vector2(-0.006, 0), Vector2(-0.006, 0.022), Vector2(-0.017, 0.022), Vector2(0, 0.043), Vector2(0.017, 0.022), Vector2(0.006, 0.022), Vector2(0.006, 0)]), 0.003, Blocks.material("#e6c36a r0.4 m0.5")), Vector3(-1.075, 1.074, front + 0.003))
	_lever = pivot(Vector3(-1.075, 0.9, front))
	cylinder(0.026, 0.012, Vector3(0, 0, 0.006), "#b08a45 r0.34 m0.85", _lever).rotation.x = PI / 2.0
	rounded(Vector3(0.014, 0.1, 0.012), 0.004, Vector3(0, 0.045, 0.016), "#b08a45 r0.34 m0.85", _lever)
	ball(0.015, Vector3(0, 0.1, 0.018), "#14565c r0.3", _lever)
	handle("Open the small door", Vector3(0.24, 0.24, 0.1), Vector3(-1.075, 0.93, front + 0.03), func(_player: Player) -> void: open_door())


func _build_slate() -> void:
	var slate := pivot(Vector3(0.15, 1.83, -0.33))
	rounded(Vector3(0.84, 0.52, 0.02), 0.006, Vector3.ZERO, "rest_wood_loose", slate)
	box(Vector3(0.78, 0.46, 0.006), Vector3(0, 0, 0.009), "#20282a r0.9", slate)
	words("Guests", 0.075, Vector3(0, 0.17, 0.014), Color("8fd0c8"), "hand", slate)
	_slate = words("", 0.064, Vector3(-0.365, -0.055, 0.014), Color("e9e9df"), "hand", slate)
	_slate.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_slate.line_spacing = -12.0


# --- Living


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(global_position) > 9.0:
		return
	step(delta)


func step(delta: float) -> void:
	if _mussel.visible:
		_mussel_at.y = maxf(_mussel_at.y - delta * 0.12, WATER.position.y + 0.01)
		_mussel.position = _mussel_at
	for one: Lobster in lobsters:
		if one.node.visible:
			_walk(one, delta)


func _walk(one: Lobster, delta: float) -> void:
	if one.wait > 0.0:
		one.wait -= delta
		return
	var way := one.goal - one.at
	if way.length() < 0.02:
		_arrive(one)
		return
	var wanted := atan2(-way.y, way.x)
	var off := angle_difference(one.heading, wanted)
	one.heading += clampf(off, -delta * 0.9, delta * 0.9)
	if absf(off) < 0.6:
		var pace := 0.075 if one.leaving else 0.05
		var next := one.at + way.normalized() * minf(pace * delta, way.length())
		if not one.leaving and _crowded(one, next): # Polite: it waits, then goes elsewhere.
			one.wait = 1.0 + one.id
			one.goal = _somewhere(one)
			return
		one.walked += one.at.distance_to(next) * 260.0
		one.at = next
	else:
		one.walked += delta * 6.0
	_place(one)


func _crowded(one: Lobster, next: Vector2) -> bool:
	return lobsters.any(func(other: Lobster) -> bool:
		return other != one and other.node.visible and next.distance_to(other.at) < REACH * 1.5 and next.distance_to(other.at) < one.at.distance_to(other.at))


func _somewhere(one: Lobster) -> Vector2:
	var best := one.at
	for i: int in 6:
		var there := Vector2(randf_range(WATER.position.x + REACH, WATER.end.x - REACH), randf_range(-0.02, WATER.end.z - 0.12))
		if lobsters.all(func(other: Lobster) -> bool: return other == one or not other.node.visible or other.at.distance_to(there) > REACH * 1.6):
			best = there
	return best


func _arrive(one: Lobster) -> void:
	if one.leaving:
		if one.goal.x > WATER.position.x - 0.1:
			one.goal = Vector2(WATER.position.x - 0.3, DOORWAY.y)
			return
		one.node.hide()
		one.leaving = false
		freed = one.id
		sound("aquarium_plop", Vector3(-1.05, 1.2, 0), -10.0, 0.7)
		Captions.say(self, "%s goes up, and does not look back." % NAMES[one.id])
		_swing_door(false)
		_forget_later()
		return
	if _mussel.visible and Vector2(_mussel_at.x, _mussel_at.z).distance_to(one.at) < 0.2:
		_mussel.hide()
		fed += 1
		sound("aquarium_shell", Vector3(one.at.x, 0.8, one.at.y), -12.0)
		Captions.say(self, ["%s takes it, with some difficulty, because of the ribbons.", "%s eats it politely.", "%s takes it under the rock."][fed % 3] % NAMES[one.id])
		one.wait = 6.0
		return
	one.goal = _somewhere(one)
	one.wait = randf_range(3.0, 14.0)


func _place(one: Lobster) -> void:
	one.node.position = Vector3(one.at.x, WATER.position.y + 0.006, one.at.y)
	one.node.rotation.y = one.heading
	one.skin.set_shader_parameter(&"steps", one.walked)


func feed() -> void:
	if _mussel.visible:
		Captions.say(self, "They have seen it. They do not hurry.")
		return
	_mussel_at = Vector3(randf_range(-0.2, 0.7), WATER.end.y, 0.05)
	_mussel.position = _mussel_at
	_mussel.show()
	sound("aquarium_plop", _mussel_at, -10.0, 1.3)
	var nearest: Lobster = null
	for one: Lobster in lobsters:
		if one.node.visible and not one.leaving and (nearest == null or absf(one.at.x - _mussel_at.x) < absf(nearest.at.x - _mussel_at.x)):
			nearest = one
	if nearest == null:
		return
	var side := 1.0 if nearest.at.x > _mussel_at.x else -1.0
	nearest.goal = Vector2(_mussel_at.x + side * 0.13, _mussel_at.z)
	nearest.wait = 0.8


## Lets one go: whoever is nearest. The others are asked again another evening.
func open_door() -> void:
	var tween := create_tween()
	tween.tween_property(_lever, "rotation:z", -1.1, 0.25)
	tween.tween_property(_lever, "rotation:z", 0.0, 0.5)
	sound("restaurant_larder_latch", Vector3(-1.07, 0.95, 0.3), -6.0)
	if freed >= 0:
		Captions.say(self, "It stays shut. One is upstairs already, and the others are thinking about it.")
		return
	if lobsters.any(func(one: Lobster) -> bool: return one.leaving):
		return
	var nearest := lobsters[0]
	for one: Lobster in lobsters:
		if one.at.x < nearest.at.x:
			nearest = one
	nearest.leaving = true
	nearest.wait = 0.0
	nearest.goal = DOORWAY + Vector2(0.12, 0)
	_swing_door(true)
	Captions.say(self, "A small brass door. %s has been waiting by it for years." % NAMES[nearest.id])


func _swing_door(open: bool) -> void:
	create_tween().tween_property(_door, "rotation:y", 1.9 if open else 0.0, 0.8).set_trans(Tween.TRANS_SINE)


func _forget_later() -> void:
	var home := Personne.of(self)
	if home == null:
		slate_knows = true
		_show()
		return
	home.when_unseen(self, Vector3(0.15, 1.83, -0.3), func() -> void:
		slate_knows = true
		_show())


func _who_looks() -> String:
	for one: Lobster in lobsters:
		if one.node.visible:
			one.wait = maxf(one.wait, 2.0)
	var here := lobsters.filter(func(one: Lobster) -> bool: return one.node.visible)
	return "%s looks at you. Or past you." % NAMES[(here[fed % here.size()] as Lobster).id]


func _show() -> void:
	var lines: Array[String] = []
	for i: int in NAMES.size():
		lines.append(NAMES[i] + ("  -  moved upstairs, level 4" if i == freed and slate_knows else "  -  " + HABITS[i]))
	_slate.text = "\n".join(lines)
	for one: Lobster in lobsters:
		one.node.visible = one.id != freed


func capture() -> Dictionary:
	return {"freed": freed, "fed": fed}


func restore(state: Dictionary) -> void:
	freed = clampi(int(state.get("freed", -1)), -1, NAMES.size() - 1)
	fed = int(state.get("fed", 0))
	slate_knows = freed >= 0
	_show()
