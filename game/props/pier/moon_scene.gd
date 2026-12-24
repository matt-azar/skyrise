class_name PierMoonScene
extends Node3D
## One painted scene of the moon ride, from data/pier_moon/ride.json. It is built
## once, and draws and moves only while a boat with somebody in it is near.

const CEILING := 3.76

var from := 0.0
var to := 0.0
var words := ""
## Where the narrator's horn is, or zero if this scene uses the last one.
var horn := Vector3.ZERO
var lamp_at := Vector3.ZERO
var lamp_color := Color.WHITE

var _power := 0.0
var _wanted := 0.0
var _time := 0.0
var _paints: Dictionary[String, ShaderMaterial] = {}
var _bulbs: PierBulbs
var _tin: ShaderMaterial
var _movers: Array[Dictionary] = []
var _gears: Array[Node3D] = []
var _speeds: Array[float] = []
var _her: Node3D
## How much of the scene has gone by, for things that come up slowly.
var _progress := 0.0


static func make(about: Dictionary, gear: Mesh) -> PierMoonScene:
	var made := PierMoonScene.new()
	made.name = String(about.id).capitalize()
	made.from = about.from
	made.to = about.to
	made.words = "pier_moon/" + String(about.id)
	if about.horn != null:
		made.horn = _spot(about.horn)
	made.visible = false
	made._build(about, gear)
	return made


static func _spot(at: Array) -> Vector3:
	return Vector3(at[0], at[1], at[2])


## Clicks the lamps on or off.
func light(on: bool, at_once := false) -> void:
	_wanted = 1.0 if on else 0.0
	if at_once:
		_power = _wanted
		_show_power()


func is_lit() -> bool:
	return _wanted > 0.0


## Puts the girl in the yellow coat here, or takes her away.
func place_her(here: bool) -> void:
	if _her != null:
		_her.visible = here


func has_her() -> bool:
	return _her != null and _her.visible


## Moves everything. `progress` runs from 0 to 1 while a boat goes through.
func run(delta: float, progress: float) -> void:
	_time += delta
	_progress = move_toward(_progress, progress, delta * 0.5)
	if _power != _wanted:
		_power = move_toward(_power, _wanted, delta * (5.0 if _wanted > 0.0 else 0.9))
		_show_power()
	for mover: Dictionary in _movers:
		_move(mover)
	for i: int in _gears.size():
		_gears[i].rotation.z = _time * TAU * _speeds[i] * 0.5


func _show_power() -> void:
	var now := _power
	if _wanted > 0.0 and _power < 1.0: # The lamps catch at the second try.
		now = 0.15 if _power > 0.35 and _power < 0.6 else _power
	for material: ShaderMaterial in _paints.values():
		material.set_shader_parameter(&"power", now)
	if _bulbs != null:
		_bulbs.dim(now)
	if _tin != null:
		_tin.set_shader_parameter(&"power", now)


func _enter_tree() -> void:
	_aim.call_deferred()


## The paint's lamps are places in the building, so they wait for the scene to be in it.
func _aim() -> void:
	if not is_inside_tree():
		return
	for material: ShaderMaterial in _paints.values():
		for key: String in ["a", "b"]:
			material.set_shader_parameter("lamp_" + key, to_global(material.get_meta(key)))


func _build(about: Dictionary, gear: Mesh) -> void:
	lamp_at = _spot(about.lamps[0])
	lamp_color = Color(String(about.lamps[0][3]))
	var still: Dictionary[String, SurfaceTool] = {}
	var known: Dictionary[String, Array] = {} # Node and place of the flats others hang on
	for flat: Dictionary in about.flats:
		_add_flat(flat, about, still, known)
	if about.her != null:
		var parent := _home(about.her, known)
		_her = Node3D.new()
		_her.transform = (parent[1] as Transform3D) * _place(about.her)
		(parent[0] as Node3D).add_child(_her)
		var tool := PierMoonFlats.start()
		PierMoonFlats.cut(tool, "girl")
		_show(tool, "pier", about, _her)
		_her.visible = false
	for sheet: String in still:
		_show(still[sheet], sheet, about, self)
	for gear_at: Array in about.gears:
		var node := MeshInstance3D.new()
		node.mesh = gear
		node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(gear_at[3])).scaled(Vector3.ONE * float(gear_at[4]) * 2.0), _spot(gear_at))
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		var hub := Node3D.new()
		hub.transform = node.transform
		add_child(hub)
		node.transform = Transform3D.IDENTITY
		hub.add_child(node)
		_gears.append(node)
		_speeds.append(gear_at[5])
	if about.lights != null:
		var places := PackedVector3Array()
		var a := Vector2(about.lights[0], about.lights[1])
		var b := Vector2(about.lights[2], about.lights[3])
		var count := roundi(a.distance_to(b) / 0.34)
		for i: int in count + 1:
			var at := a.lerp(b, float(i) / count)
			places.append(Vector3(at.x + 0.02 * signf(at.x + 4.5), 0.41, at.y))
		_bulbs = PierBulbs.at(self, places, Color("ffc27a"), 0.0, 0.02)
	if about.has("starry"):
		_tin = ShaderMaterial.new()
		_tin.shader = preload("res://game/props/pier/moon_stars.gdshader")
		for wall: Array in about.starry:
			var sheet := QuadMesh.new()
			sheet.size = Vector2(wall[3], 3.7)
			sheet.material = _tin
			var node := MeshInstance3D.new()
			node.mesh = sheet
			node.position = Vector3(wall[0], 1.86, wall[1])
			node.rotation.y = deg_to_rad(wall[2])
			node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			add_child(node)
	_show_power()


## The node a flat hangs on, and where that is in it.
func _home(flat: Dictionary, known: Dictionary[String, Array]) -> Array:
	return known[String(flat.on)] if flat.has("on") else [self, Transform3D.IDENTITY]


static func _place(flat: Dictionary) -> Transform3D:
	var turn: Vector3 = Vector3(0, 0, deg_to_rad(flat.get("yaw", 0.0))) if flat.has("on") else Vector3(0, deg_to_rad(flat.get("yaw", 0.0)), 0)
	return Transform3D(Basis.from_euler(turn).scaled(Vector3.ONE * float(flat.get("scale", 1.0))), _spot(flat.at))


func _add_flat(flat: Dictionary, about: Dictionary, still: Dictionary[String, SurfaceTool], known: Dictionary[String, Array]) -> void:
	var parent := _home(flat, known)
	var at: Transform3D = (parent[1] as Transform3D) * _place(flat)
	var id: String = flat.flat
	var sheet: String = PierMoonFlats.about(id).sheet
	var moves := flat.has("do")
	var tool: SurfaceTool
	var place := Transform3D.IDENTITY
	var node: Node3D = parent[0]
	if moves:
		node = Node3D.new()
		node.transform = at
		(parent[0] as Node3D).add_child(node)
		var how: Array = flat.do
		_movers.append({"node": node, "home": at, "how": how[0], "far": float(how[1]), "rate": float(how[2]), "phase": float(how[3])})
		tool = PierMoonFlats.start()
	else:
		place = at
		if node != self: # Still, but on something that moves
			tool = PierMoonFlats.start()
		else:
			if not still.has(sheet):
				still[sheet] = PierMoonFlats.start()
			tool = still[sheet]
	PierMoonFlats.cut(tool, id, place, flat.get("flip", false))
	var size := float(flat.get("scale", 1.0))
	if flat.get("string", false):
		PierMoonFlats.batten(tool, -0.01, (CEILING - float(flat.at[1])) / size, 0.005 / size, place)
	if flat.get("rod", false):
		PierMoonFlats.batten(tool, -0.42 / size, 0.12, 0.018 / size, place)
	if moves or node != self:
		_show(tool, sheet, about, node)
	if flat.has("id"):
		known[String(flat.id)] = [node, place]


func _show(tool: SurfaceTool, sheet: String, about: Dictionary, parent: Node3D) -> void:
	if not _paints.has(sheet):
		var material := ShaderMaterial.new()
		material.shader = preload("res://game/props/pier/moon_flat.gdshader")
		material.set_shader_parameter(&"paint", PierMoonFlats.paint(sheet))
		material.set_shader_parameter(&"luminous", PierMoonFlats.luminous(sheet))
		for i: int in 2:
			var key := "ab"[i]
			material.set_meta(key, _spot(about.lamps[i]))
			material.set_shader_parameter("color_" + key, Color(String(about.lamps[i][3])))
			material.set_shader_parameter("strong_" + key, float(about.lamps[i][4]))
		_paints[sheet] = material
	tool.set_material(_paints[sheet])
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(node)


## Old clockwork: it goes evenly, except where a tooth is worn.
func _move(mover: Dictionary) -> void:
	var node: Node3D = mover.node
	var home: Transform3D = mover.home
	var far: float = mover.far
	var turn := TAU * (_time * float(mover.rate) + float(mover.phase))
	var wave := sin(turn + 0.12 * sin(turn * 5.0))
	var pulse := smoothstep(0.1, 0.8, wave)
	match String(mover.how):
		"sway":
			node.position = home.origin + home.basis.x * far * wave + Vector3.UP * 0.025 * cos(turn * 2.0)
		"bob":
			node.position = home.origin + Vector3.UP * far * wave
			node.basis = home.basis * Basis(Vector3.BACK, 0.03 * sin(turn * 0.7))
		"wave", "rock", "swing":
			node.basis = home.basis * Basis(Vector3.BACK, deg_to_rad(far) * wave)
		"breathe":
			node.basis = home.basis.scaled(Vector3.ONE * (1.0 + far * wave))
		"puff":
			node.position = home.origin + Vector3.UP * far * wave + home.basis.x * far * 0.8 * cos(turn)
			node.basis = home.basis * Basis(Vector3.BACK, 0.25 * wave)
		"flap":
			node.basis = home.basis * Basis(Vector3.RIGHT, deg_to_rad(far) * wave)
		"fly":
			node.position = home.origin + home.basis.x * far * wave + Vector3.UP * 0.12 * cos(turn * 2.0)
		"sprout":
			node.position = home.origin + Vector3.UP * far * (pulse - 1.0)
		"nod":
			node.position = home.origin + Vector3.UP * far * absf(wave)
			node.basis = home.basis * Basis(Vector3.BACK, 0.06 * wave)
		"sip", "pour":
			node.basis = home.basis * Basis(Vector3.BACK, -deg_to_rad(far) * pulse)
		"turn":
			node.basis = home.basis * Basis(Vector3.UP, deg_to_rad(far) * wave)
		"rise":
			node.position = home.origin + Vector3.DOWN * far * (1.0 - smoothstep(0.0, 0.62, _progress))
