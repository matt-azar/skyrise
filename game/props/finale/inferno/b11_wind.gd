class_name B11Wind
extends FinaleAct
## The whirlwind of the second circle. The ledge winds down round the shaft, and at three
## places the wind blows up along it. It comes in gusts that can be seen on their way. Behind
## the ruins at the end of each stretch there is shelter. A gust only pushes the player
## back to the ones before.
##
## Round a column of bright mist go two rivers of souls, larger ones that pass close by, and
## the two who hold each other. All of it turns by `_turned`, so that it can slow down.

const WHIRL := preload("res://game/props/finale/inferno/b11_whirl.gdshader")
const GUST := preload("res://game/props/finale/inferno/b11_gust.gdshader")
const EYE := preload("res://game/props/finale/inferno/b11_eye.gdshader")
const MIST := preload("res://game/props/finale/inferno/b11_mist.gdshader")
const THINGS := "res://art/models/finale_rock/b11_things.glb"
const START := deg_to_rad(200.0) # These four are the same as in tools/finale/land/b11.py.
const TURNS := 1.35
const DROP := 7.0
const MIDDLE := 15.25
const STRETCHES: Array[Vector2] = [Vector2(100, 165), Vector2(205, 270), Vector2(310, 375)] # Degrees along the ledge.
const SHELTER := 11.0 # Degrees that the ruins shield.
const COMES := 1.4 ## Seconds in which a gust can be seen coming, blows, and is gone again.
const BLOWS := 2.6
const CALM := 5.2
const FORCE := 7.5
const TURNING := 0.2 # Radians the storm turns in a second.
const HUSH := 14.0 ## Seconds that the wind is silent when the last stretch is behind the player.
const KINDS: Array[String] = ["reach", "curled", "thrown", "weeping", "limp", "spread", "embrace", "leads", "parted", "follows", "reach"]
const RIVERS := 2
const NEAR_SOULS := 250
const FAR_SOULS := 230
const LARGE: Array[String] = ["b11_reach", "b11_thrown", "embrace", "b11_weeping", "parted", "b11_limp", "b11_spread", "embrace", "b11_curled", "b11_reach", "b11_thrown", "parted"]
const LEAVES := 900
const FLASHES := 13.0 # Seconds between lightnings, about.
const HEART := 5.0 # Energy of the second key light, as in tools/floors/inferno_b11.py.

static var _things: Dictionary[String, ArrayMesh] = {}

var _time := 0.0
var _howls: Array[AudioStreamPlayer3D] = []
var _winds: Array[ShaderMaterial] = [] # Two for each stretch: rain and dust.
var _storm: Array[ShaderMaterial] = [] # Whatever turns.
var _mist: Array[ShaderMaterial] = []
var _turned := 0.0
var _hush := 0.0 # How silent the wind is, from 0 to 1.
var _silent := 0.0 # Seconds that it stays so.
var _flash := 0.0
var _far := 0.0 # How far along the ledge the player has been, in degrees.


## A place on the ledge, by degrees along it.
static func on_ledge(degrees: float, out := MIDDLE) -> Vector3:
	var a := START + deg_to_rad(degrees)
	return Vector3(cos(a) * out, -DROP * clampf(degrees / (TURNS * 360.0), 0.0, 1.0), sin(a) * out)


## Where the player is along the ledge, in degrees.
func along() -> float:
	var at := player_at()
	var turn := rad_to_deg(fposmod(atan2(at.z, at.x) - START, TAU))
	return turn + 360.0 if turn < TURNS * 360.0 - 360.0 and at.y < on_ledge(turn).y - 2.6 else turn


## How hard the wind blows on a stretch now, from 0 to 1.
func strength(stretch: int) -> float:
	var at := fposmod(_time + stretch * 2.9, COMES + BLOWS + CALM)
	return smoothstep(COMES * 0.7, COMES, at) * (1.0 - smoothstep(COMES + BLOWS, COMES + BLOWS + 0.5, at)) * (1.0 - _hush)


## How far the next gust on a stretch has come from its far end, from 0 to 1. At 1 it blows.
func front(stretch: int) -> float:
	return clampf(fposmod(_time + stretch * 2.9, COMES + BLOWS + CALM) / COMES, 0.0, 1.0)


## How much the wind moves something at a place on the ledge. It stirs a little before a gust is there.
func wind_at(degrees: float) -> float:
	for i: int in STRETCHES.size():
		var stretch := STRETCHES[i]
		if degrees > stretch.x - 8.0 and degrees < stretch.y + 8.0:
			var t := clampf(inverse_lerp(stretch.x, stretch.y, degrees), 0.0, 1.0)
			var came := front(i)
			var coming := smoothstep(0.75 - t, 1.0 - t, came) * 0.6 * (1.0 - _hush) if came < 1.0 else 0.0
			return maxf(0.12, maxf(coming, strength(i)))
	return 0.12


## The wind falls silent for some seconds.
func hush(seconds: float) -> void:
	_silent = maxf(_silent, seconds)


func is_silent() -> bool:
	return _hush > 0.9


## A mesh from tools/finale/b11_things.py.
static func thing(name: String) -> ArrayMesh:
	if _things.is_empty():
		var scene := (load(THINGS) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_things[String(node.name)] = (node as MeshInstance3D).mesh as ArrayMesh
		scene.free()
	return _things[name]


func focus() -> Vector3:
	for stretch: Vector2 in STRETCHES:
		if _far < stretch.y:
			return to_global(on_ledge(stretch.y - 6.0 if along() > stretch.x - 4.0 else stretch.x - 6.0) + Vector3.UP * 1.4)
	return to_global(on_ledge(TURNS * 360.0) + Vector3.UP * 1.4)


func _build() -> void:
	_add_rivers()
	_add_large()
	_add_leaves()
	_add_mist()
	_cloud(13.0, 31.0, Color("#3c3850"), Color("#f2efff"), 1.25)
	_cloud(20.0, -14.5, Color("#15121f"), Color("#8f88b8"), 0.8)
	for i: int in STRETCHES.size():
		_add_wind(i)
		var howl := loop("loop_moby_masthead_wind", on_ledge((STRETCHES[i].x + STRETCHES[i].y) / 2.0) + Vector3.UP, -60.0, 40.0)
		howl.pitch_scale = 0.8 + i * 0.07
		_howls.append(howl)
	var far := loop("loop_moby_chase_wind", Vector3(0, 6, 0), -8.0, 70.0)
	far.play()


func finish() -> void:
	super()
	hush(HUSH)


func _physics_process(delta: float) -> void:
	_time += delta
	_silent = maxf(_silent - delta, 0.0)
	_hush = move_toward(_hush, 1.0 if _silent > 0.0 else 0.0, delta / 1.5)
	var here := along()
	if player().is_on_floor():
		_far = maxf(_far, minf(here, _far + 20.0))
	for i: int in STRETCHES.size():
		var blowing := strength(i)
		for material: ShaderMaterial in [_winds[i * 2], _winds[i * 2 + 1]]:
			material.set_shader_parameter(&"strength", blowing)
			material.set_shader_parameter(&"front", front(i) if _hush < 0.3 else 1.0)
		_howls[i].volume_db = lerpf(-46.0, -2.0, blowing)
		if blowing > 0.01 and not _howls[i].playing:
			_howls[i].play()
		var stretch := STRETCHES[i]
		if blowing > 0.1 and here > stretch.x + 2.0 and here < stretch.y - SHELTER and not player().frozen:
			_push(here, stretch, blowing * delta)
	if player_at().y < -DROP - 5.0: # Over the rim, and the wind brings them back.
		player().place(to_global(on_ledge(_last_shelter()) + Vector3.UP * 0.4))
	if not is_done() and here > STRETCHES[-1].y + 4.0 and here < TURNS * 360.0 + 1.0 and _far > STRETCHES[-1].x:
		finish()


func _process(delta: float) -> void:
	_turned += delta * TURNING * lerpf(1.0, 0.3, _hush)
	for material: ShaderMaterial in _storm:
		material.set_shader_parameter(&"turned", _turned)
	_lighten()


## Lightning, seldom and far inside. It swells and dies away, and never flickers.
func _lighten() -> void:
	var number := floorf(_time / FLASHES)
	var since := _time - (number + 0.2 + 0.5 * fposmod(sin(number * 12.9) * 437.5, 1.0)) * FLASHES
	var now := smoothstep(0.0, 0.18, since) * exp(-maxf(since - 0.18, 0.0) * 2.6) if since > 0.0 else 0.0
	now += 0.6 * smoothstep(0.7, 0.85, since) * exp(-maxf(since - 0.85, 0.0) * 1.7) if since > 0.7 else 0.0
	now = now if now > 0.004 else 0.0
	if now == 0.0 and _flash == 0.0:
		return
	_flash = now
	var turn := number * 2.4
	var at := to_global(Vector3(cos(turn) * 3.0, 3.0 + 9.0 * fposmod(number * 0.618, 1.0), sin(turn) * 3.0))
	for material: ShaderMaterial in _mist:
		material.set_shader_parameter(&"flash", Vector4(at.x, at.y, at.z, now))
	FinaleGround.of(self).shine("key_b", Color("#d3cef2"), HEART * (1.0 + 0.45 * now))


## For the pictures: a gust blows on a stretch, and lightning.
func show_gust(stretch: int) -> void:
	_time = COMES + 0.4 - stretch * 2.9 + (COMES + BLOWS + CALM)


func _last_shelter() -> float:
	var result := 20.0
	for stretch: Vector2 in STRETCHES:
		if _far > stretch.x:
			result = stretch.x - 5.0
	return result


func _push(here: float, stretch: Vector2, amount: float) -> void:
	var a := START + deg_to_rad(here)
	var back := global_basis * Vector3(sin(a), 0, -cos(a)) # Toward the start of the ledge.
	var room := deg_to_rad(here - stretch.x) * MIDDLE
	var hit := player().move_and_collide(back * minf(FORCE * amount, room))
	if hit != null: # The ground is uneven, so along it.
		player().move_and_collide(hit.get_remainder().slide(hit.get_normal()))


func _soul_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WHIRL
	material.set_shader_parameter(&"color", color)
	_storm.append(material)
	return material


func _fly(mesh: Mesh, material: Material, places: Array[Color], leans: Array[Basis], box: AABB) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, Transform3D(leans[i], Vector3.ZERO))
		many.set_instance_custom_data(i, places[i])
	many.custom_aabb = box
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Two streams that wind up round the shaft and into the light. They only turn, and seem to rise.
func _add_rivers() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var pale := _soul_material(Color("#cfc3b4"))
	pale.set_shader_parameter(&"streams", 1.0)
	for far: bool in [false, true]:
		var places: Dictionary[String, Array] = {}
		var leans: Dictionary[String, Array] = {}
		for i: int in FAR_SOULS if far else NEAR_SOULS:
			var kind := KINDS[i % KINDS.size()]
			var share := (i + dice.randf()) / float(FAR_SOULS if far else NEAR_SOULS)
			var height := lerpf(9.0, 28.5, pow(share, 0.85)) if far else lerpf(-11.0, 9.0, share)
			# Close together in the middle of the stream, and fewer on its edges.
			var out_ := (dice.randf() + dice.randf() + dice.randf() - 1.5) * 1.7
			var up := (dice.randf() + dice.randf() + dice.randf() - 1.5) * 1.6
			var stream := _river(height)
			var turn := stream.y + (i % RIVERS) * TAU / RIVERS + dice.randf_range(-0.12, 0.12)
			if not places.has(kind):
				places[kind] = [] as Array[Color]
				leans[kind] = [] as Array[Basis]
			places[kind].append(Color(minf(stream.x + out_, 11.9), height + up, dice.randf(), turn / TAU))
			var roll := dice.randf_range(-0.6, 0.6) + (PI if dice.randf() < 0.12 else 0.0)
			leans[kind].append(Basis.from_euler(Vector3(-0.38 + dice.randf_range(-0.35, 0.35), dice.randf_range(-0.4, 0.4), roll)).scaled(Vector3.ONE * dice.randf_range(0.95, 1.25)))
		for kind: String in places:
			_fly(thing(kind + ("_far" if far else "_near")), pale, places[kind], leans[kind], AABB(Vector3(-14, 6, -14), Vector3(28, 27, 28)) if far else AABB(Vector3(-14, -15, -14), Vector3(28, 28, 28)))


## How far out the middle of a river is at a height, and how far round.
func _river(height: float) -> Vector2:
	var turn := 0.0
	var out_ := 0.0
	var at := -11.0
	while at <= height:
		out_ = lerpf(10.2, 5.2, smoothstep(2.0, 27.0, at)) - 1.6 * smoothstep(-2.0, -11.0, at)
		turn -= 0.25 / (out_ * 0.36) # It climbs a third as much as it goes round.
		at += 0.25
	return Vector2(out_, turn)


## Those that fly up along the ledge, within a few meters of it.
func _add_large() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	var pale := _soul_material(Color("#d8ccbc"))
	pale.set_shader_parameter(&"along", true)
	FinaleFigures.carve(pale)
	pale.set_shader_parameter(&"streams", 1.0)
	for i: int in LARGE.size():
		var mesh := FinaleFigures.mesh(LARGE[i]) if LARGE[i].begins_with("b11") else thing(LARGE[i])
		var size := dice.randf_range(1.3, 1.65)
		var lower := mesh.get_aabb().get_center() * size # The figures stand on their own feet.
		var place: Array[Color] = [Color(dice.randf_range(10.9, 12.0), dice.randf_range(0.7, 2.6) - (lower.y if LARGE[i].begins_with("b11") else 0.0), dice.randf(), (i + dice.randf_range(-0.25, 0.25)) / LARGE.size())]
		var lean: Array[Basis] = [Basis.from_euler(Vector3(-0.12, dice.randf_range(-0.25, 0.25), dice.randf_range(-0.4, 0.4))).scaled(Vector3.ONE * size)]
		_fly(mesh, pale, place, lean, AABB(Vector3(-15, -10, -15), Vector3(30, 16, 30)))


func _add_leaves() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var dark := _soul_material(Color("#2c2436"))
	dark.set_shader_parameter(&"leaves", true)
	var places: Array[Color] = []
	var leans: Array[Basis] = []
	for i: int in LEAVES:
		places.append(Color(dice.randf_range(5.0, 12.8), dice.randf_range(-9.0, 18.0), dice.randf(), dice.randf()))
		leans.append(Basis.from_euler(Vector3(dice.randf_range(-0.5, 0.5), dice.randf_range(-0.4, 0.4), dice.randf_range(-0.7, 0.7))).scaled(Vector3.ONE * dice.randf_range(0.5, 1.6)))
	_fly(_leaf(), dark, places, leans, AABB(Vector3(-15, -12, -15), Vector3(30, 34, 30)))


## The bright heart of the storm: skins of mist inside one another.
func _add_mist() -> void:
	var sizes: Array[float] = [1.7, 2.9, 4.3, 6.2, 8.6]
	var thick: Array[float] = [0.95, 0.7, 0.5, 0.34, 0.22]
	for i: int in sizes.size():
		var skin := part(_skin(sizes[i]), Vector3.ZERO)
		var material := ShaderMaterial.new()
		material.shader = MIST
		material.set_shader_parameter(&"noise", FinaleNoise.block())
		material.set_shader_parameter(&"thick", thick[i])
		material.set_shader_parameter(&"strength", lerpf(1.9, 0.6, i / 4.0))
		material.set_shader_parameter(&"twist", 1.0 / (0.36 * (sizes[i] + 2.5)))
		material.set_shader_parameter(&"seed", i * 5.3)
		material.render_priority = sizes.size() - i
		skin.material_override = material
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skin.sorting_offset = -sizes[i]
		_storm.append(material)
		_mist.append(material)


## A tube round the middle of the shaft, wider at its ends.
func _skin(size: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 20
	var sides := 40
	for row: int in rows + 1:
		var high := lerpf(-13.5, 30.0, row / float(rows))
		var wide := size * (1.0 + 0.55 * smoothstep(7.0, 30.0, high) + 0.35 * smoothstep(0.0, -13.0, high))
		for i: int in sides + 1:
			var a := i * TAU / sides
			tool.set_uv(Vector2(i / float(sides), row / float(rows)))
			tool.set_normal(Vector3(cos(a), 0, sin(a)))
			tool.add_vertex(Vector3(cos(a) * wide, high, sin(a) * wide))
	for row: int in rows:
		for i: int in sides:
			var first := row * (sides + 1) + i
			for corner: int in [first, first + 1, first + sides + 2, first, first + sides + 2, first + sides + 1]:
				tool.add_index(corner)
	return tool.commit()


## The rain and the dust of a stretch.
func _add_wind(stretch: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 40 + stretch
	for puffs: bool in [false, true]:
		var quad := QuadMesh.new()
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = quad
		many.instance_count = 46 if puffs else 900
		for i: int in many.instance_count:
			many.set_instance_transform(i, Transform3D.IDENTITY)
			many.set_instance_custom_data(i, Color(dice.randf(), dice.randf_range(13.2, 17.4), dice.randf_range(0.0, 1.0) * dice.randf_range(0.4, 1.0) * (3.0 if puffs else 3.8) + 0.1, dice.randf()))
		var from := on_ledge(STRETCHES[stretch].x)
		var box := AABB(from, Vector3.ZERO)
		for step: int in 7:
			box = box.expand(on_ledge(lerpf(STRETCHES[stretch].x - 6.0, STRETCHES[stretch].y + 5.0, step / 6.0), 18.5)).expand(on_ledge(lerpf(STRETCHES[stretch].x, STRETCHES[stretch].y, step / 6.0), 12.5))
		many.custom_aabb = box.grow(1.5).expand(from + Vector3.UP * 5.0)
		var material := ShaderMaterial.new()
		material.shader = GUST
		material.set_shader_parameter(&"noise", FinaleNoise.block())
		material.set_shader_parameter(&"stretch", STRETCHES[stretch])
		material.set_shader_parameter(&"puffs", puffs)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_winds.append(material)


## A sheet of turning cloud: the sky above the shaft, and the depth below it.
func _cloud(size: float, height: float, dark: Color, bright: Color, strength_: float) -> void:
	var cloud := part(_disc(size), Vector3(0, height, 0))
	var storm := ShaderMaterial.new()
	storm.shader = EYE
	_storm.append(storm)
	storm.set_shader_parameter(&"dark", dark)
	storm.set_shader_parameter(&"bright", bright)
	storm.set_shader_parameter(&"strength", strength_)
	cloud.material_override = storm


func _disc(size: float) -> Mesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * size * 2.0
	plane.orientation = PlaneMesh.FACE_Y
	return plane


func _leaf() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline: Array[Vector3] = [Vector3(0, 0, -0.07), Vector3(0.035, 0.012, 0), Vector3(0, 0, 0.09), Vector3(-0.035, 0.012, 0)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(Color.WHITE)
		tool.set_normal(Vector3.UP)
		tool.add_vertex(outline[i])
	return tool.commit()
