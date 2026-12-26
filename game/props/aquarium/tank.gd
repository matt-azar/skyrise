class_name Tank
extends Prop
## One body of water: its glass, its light, its food and what lives in it.
## data/aquarium/tanks.json describes them all. See docs/aquarium.md.
##
## Place a tank at the floor's origin: its box is in the floor's coordinates.

signal lights_changed(mode: StringName)
signal fed(food: StringName)
signal startled(at: Vector3)
signal waves_changed(on: bool)
signal filled

const GROUP := &"tanks"
const MODES: Array[StringName] = [&"day", &"dusk", &"moon", &"black", &"off"]
## Light color, brightness, water brightness, and how much things shine by themselves.
const LOOKS: Dictionary[StringName, Array] = {
	&"day": [Color.WHITE, 1.0, 0.0],
	&"dusk": [Color(1.0, 0.62, 0.42), 0.55, 0.1],
	&"moon": [Color(0.42, 0.58, 1.0), 0.22, 0.45],
	&"black": [Color(0.32, 0.12, 1.0), 0.3, 1.0],
	&"off": [Color(0.4, 0.6, 1.0), 0.025, 1.0],
}
const FADE_SECONDS := 1.8
const GLASS := 0.06
const PANE := preload("res://game/props/aquarium/pane.gdshader")
const WET := preload("res://game/props/aquarium/wet.gdshader")
const SURFACE := preload("res://game/props/aquarium/surface.gdshader")
const BACKDROP := preload("res://game/props/aquarium/scenery_backdrop.gdshader")
const DETAIL := preload("res://art/textures/aq_sea/detail.png")

## How the far water looks. See scenery_backdrop.gdshader.
const BACKDROPS: Dictionary[String, Dictionary] = {
	"ocean": {"bank": 0.35, "ridge": 0.42, "shafts": 0.5, "sand": Color("#cfc4a0")},
	"reef": {"bank": 0.22, "ridge": 0.6, "shafts": 0.35, "sand": Color("#e2d5b4"), "rock": Color("#6a5f70")},
	"kelp": {"bank": 0.25, "ridge": 0.35, "shafts": 0.45, "sand": Color("#b5a67c")},
	"harbor": {"bank": 0.12, "ridge": 0.2, "shafts": 0.15, "sand": Color("#6f6245")},
	"nine": {"bank": 0.05, "ridge": 0.0, "shafts": 0.1, "sand": Color("#857d60")},
	"den": {"bank": 0.1, "ridge": 0.75, "shafts": 0.1, "sand": Color("#b5a67c")},
	"midnight": {"bank": -20.0, "ridge": -1.0, "shafts": 0.0},
}

@export var tank_id := ""

var is_filled := false
var facts: Dictionary = {}
## The water, in the tank's own space.
var water := AABB()
## Dry boxes inside the water.
var hollows: Array[AABB] = []
var lights: StringName = &"day"
## 0 to 1. Things that shine by themselves use it.
var glow := 0.0
## 0 to 1. How bright the tank is now, compared with day.
var brightness := 1.0
var morsels: Array[Morsel] = []
## False while nobody can see the tank.
var awake := true
## False while the wave machine is off: the water stands still.
var waves := true
## The lamp under the water, as last given to `set_lamp`.
var lamp_now: Array = [Vector3.ZERO, 0.0, Color.WHITE]

var _materials: Array[ShaderMaterial] = []
var _lamps: Array[OmniLight3D] = []
var _look: Array = LOOKS[&"day"]
var _fade: Tween
var _crumbs: MultiMeshInstance3D


static func find(from: Node, id: String) -> Tank:
	for node: Node in from.get_tree().get_nodes_in_group(GROUP):
		if (node as Tank).tank_id == id:
			return node as Tank
	return null


static func all(from: Node) -> Array[Tank]:
	var result: Array[Tank] = []
	result.assign(from.get_tree().get_nodes_in_group(GROUP))
	return result


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	facts = SeaLife.tanks()[tank_id]
	water = SeaLife.box(facts)
	for hollow: Dictionary in facts.get("hollows", []):
		hollows.append(SeaLife.box(hollow))
	_build_walls()
	await FloorManager.breathe(self)
	for side: String in facts.glass:
		_build_glass(side)
		await FloorManager.breathe(self)
	for at: Array in facts.glow_at:
		_add_lamp(SeaLife.vector(at))
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = water
	seen.screen_entered.connect(func() -> void: awake = true)
	seen.screen_exited.connect(func() -> void: awake = false)
	add_child(seen)
	await _fill()
	await FloorManager.breathe(self)
	_apply(_look)
	is_filled = true
	filled.emit()


## Puts in the scenery and the animals.
func _fill() -> void:
	Scenery.dress(self)
	await FloorManager.breathe(self)
	for shoal: Dictionary in facts.shoals:
		add_child(Shoal.new(self, shoal.species, int(shoal.count)))
		await FloorManager.breathe(self)
	SoftLife.fill(self)


func _process(delta: float) -> void:
	for morsel: Morsel in morsels:
		morsel.age += delta
		morsel.at.y = maxf(morsel.at.y - Morsel.SINK_SPEED * delta, water.position.y + 0.05)
	if morsels.any(func(morsel: Morsel) -> bool: return morsel.is_gone()):
		morsels = morsels.filter(func(morsel: Morsel) -> bool: return not morsel.is_gone())
	if awake:
		_show_crumbs()


# --- Water and light ---

## A material that follows this tank's water and lights.
func wet(shader: Shader, values := {}) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = shader
	for key: String in values:
		result.set_shader_parameter(key, values[key])
	adopt(result)
	return result


## Makes a material that includes water.gdshaderinc follow this tank.
func adopt(result: ShaderMaterial) -> void:
	var origin := global_position if is_inside_tree() else Vector3.ZERO
	result.set_shader_parameter(&"box_min", origin + water.position)
	result.set_shader_parameter(&"box_max", origin + water.end)
	var hollow := hollows[0] if not hollows.is_empty() else AABB(Vector3.UP * 9000.0, Vector3.ZERO)
	result.set_shader_parameter(&"hollow_min", origin + hollow.position)
	result.set_shader_parameter(&"hollow_max", origin + hollow.end)
	result.set_shader_parameter(&"water_color", Color(String(facts.color)))
	result.set_shader_parameter(&"murk", float(facts.murk))
	result.set_shader_parameter(&"caustics", float(facts.caustics) if waves else 0.0)
	result.set_shader_parameter(&"gloom", float(facts.get("gloom", 0.0)))
	_materials.append(result)
	_light(result, _look)


## A plain underwater material. See wet.gdshader for what `values` can hold.
func paint(color: Color, values := {}) -> ShaderMaterial:
	return wet(WET, {"color": color}.merged(values))


func set_lights(mode: StringName, instant := false) -> void:
	if not LOOKS.has(mode):
		return
	lights = mode
	if _fade != null:
		_fade.kill()
	var wanted := LOOKS[mode]
	if instant or not is_inside_tree():
		_apply(wanted)
	else:
		var from := _look
		_fade = create_tween()
		_fade.tween_method(func(amount: float) -> void:
				_apply([(from[0] as Color).lerp(wanted[0], amount), lerpf(from[1], wanted[1], amount),
						lerpf(from[2], wanted[2], amount)]),
				0.0, 1.0, FADE_SECONDS)
	lights_changed.emit(mode)


## Turns the lights over the tank down by this much, 0 to 1, for a light of somebody's own. It
## is still the same time of day for the animals.
func shade(amount: float) -> void:
	if _fade != null:
		_fade.kill()
	var full := LOOKS[lights]
	_apply([(full[0] as Color).lerp(Color(0.45, 0.62, 1.0), 0.6 * amount), float(full[1]) * lerpf(1.0, 0.3, amount), full[2]])


## Starts or stops the wave machine. Still water throws no moving light.
func set_waves(on: bool, instant := false) -> void:
	if waves == on:
		return
	waves = on
	var full := float(facts.caustics)
	var settle := func(amount: float) -> void:
		for material: ShaderMaterial in _materials:
			material.set_shader_parameter(&"caustics", full * amount)
	if instant or not is_inside_tree():
		settle.call(1.0 if on else 0.0)
	else:
		create_tween().tween_method(settle, 0.0 if on else 1.0, 1.0 if on else 0.0, 3.0)
	waves_changed.emit(on)


## Moves a lamp under the water, such as the one on the diving bell. In the
## world's space. A reach of 0 puts it out.
func set_lamp(at: Vector3, reach: float, color := Color.WHITE) -> void:
	lamp_now = [at, reach, color]
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"lamp", Vector4(at.x, at.y, at.z, reach))
		material.set_shader_parameter(&"lamp_color", color)


func _apply(look: Array) -> void:
	_look = look
	brightness = look[1]
	glow = look[2]
	for material: ShaderMaterial in _materials:
		_light(material, look)
	var color := Color(String(facts.color)).lerp(Color(String(facts.light)), 0.35) * (look[0] as Color)
	for lamp: OmniLight3D in _lamps:
		lamp.light_color = color
		lamp.light_energy = 1.5 * float(facts.power) * brightness


func _light(material: ShaderMaterial, look: Array) -> void:
	material.set_shader_parameter(&"light_color", Color(String(facts.light)) * (look[0] as Color))
	material.set_shader_parameter(&"light_power", float(facts.power) * float(look[1]))
	material.set_shader_parameter(&"glow", float(look[2]))


## The tank lights the room in front of its glass.
func _add_lamp(at: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.omni_range = 5.5
	lamp.omni_attenuation = 1.2
	lamp.light_specular = 0.0
	lamp.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(lamp)
	_lamps.append(lamp)


# --- Animals ---

func has_water_at(at: Vector3, margin := 0.0) -> bool:
	if not water.grow(-margin).has_point(at):
		return false
	return not hollows.any(func(hollow: AABB) -> bool: return hollow.grow(margin).has_point(at))


## The nearest place a swimmer of this size can be.
func keep_in(at: Vector3, margin: float) -> Vector3:
	var room := (water.size / 2.0 - Vector3.ONE * 0.01).max(Vector3.ZERO)
	var gap := Vector3.ONE * margin
	gap = gap.min(room)
	at = at.clamp(water.position + gap, water.end - gap)
	for hollow: AABB in hollows:
		var dry := hollow.grow(margin)
		if dry.has_point(at):
			# The tunnel lies on the bottom, so out is up or to either side.
			var up := dry.end.y - at.y
			var north := at.z - dry.position.z
			var south := dry.end.z - at.z
			if up <= north and up <= south and dry.end.y < water.end.y - gap.y:
				at.y = dry.end.y
			elif north < south:
				at.z = dry.position.z
			else:
				at.z = dry.end.z
	return at


## Drops food at a place in the tank's own space.
func feed(food: StringName, at: Vector3) -> void:
	morsels.append(Morsel.new(food, keep_in(at, 0.15)))
	Facts.announce(&"device_used", "%s_fed" % tank_id, {"food": food})
	fed.emit(food)


## The nearest food that an animal with this diet wants, or null.
func nearest_morsel(at: Vector3, diet: Array) -> Morsel:
	var best: Morsel = null
	for morsel: Morsel in morsels:
		if String(morsel.food) in diet and not morsel.is_gone() \
				and (best == null or at.distance_squared_to(morsel.at) < at.distance_squared_to(best.at)):
			best = morsel
	return best


func startle(at: Vector3) -> void:
	startled.emit(at)


func capture() -> Variant:
	return {"lights": String(lights)}


func restore(state: Variant) -> void:
	set_lights(StringName(String((state as Dictionary).get("lights", "day"))), true)


# --- Building ---

## The far sides, the bottom and the surface, seen through the water.
func _build_walls() -> void:
	# Furnished tanks look out on open water. A bare one, the Well, has real walls.
	var wall := paint(Color(0.45, 0.62, 0.66), {"speckle": 0.3}) if String(facts.scenery).is_empty() \
			else wet(BACKDROP, {"detail": DETAIL}.merged(BACKDROPS.get(facts.scenery, {})))
	var middle := water.get_center()
	var half := water.size / 2.0
	var glass: Array = facts.glass
	var sides: Dictionary[String, Vector3] = {
		"north": Vector3(0, 0, 1), "south": Vector3(0, 0, -1), "west": Vector3(1, 0, 0), "east": Vector3(-1, 0, 0),
	}
	for side: String in sides:
		if side in glass or side in facts.get("open", []):
			continue
		var way := sides[side]
		var wide := water.size.x if way.z != 0.0 else water.size.z
		if way.x != 0.0 and not hollows.is_empty():
			_wall_with_arch("Wall" + side.capitalize(), way.x, wall)
			continue
		_sheet("Wall" + side.capitalize(), Vector2(wide, water.size.y), middle - way * half, Basis.looking_at(-way), wall)
	if String(facts.scenery) == "midnight": # The others have sand.
		_sheet("Bottom", Vector2(water.size.x, water.size.z), Vector3(middle.x, water.position.y, middle.z),
				Basis(Vector3.RIGHT, -PI / 2.0), wall)
	_sheet("Surface", Vector2(water.size.x, water.size.z), Vector3(middle.x, water.end.y, middle.z),
			Basis(Vector3.RIGHT, PI / 2.0), wet(SURFACE))


## An end wall that the tunnel comes through.
func _wall_with_arch(id: String, facing: float, material: Material) -> void:
	const STEPS := 20
	var dry := hollows[0]
	var radius := dry.size.z / 2.0
	var spring := dry.end.y - 0.06 - radius
	var x := water.position.x if facing > 0.0 else water.end.x
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	var add := func(from: float, to: float, from_low: float, to_low: float) -> void:
		var corners: Array[Vector3] = [Vector3(x, from_low, from), Vector3(x, water.end.y, from), Vector3(x, water.end.y, to), Vector3(x, to_low, to)]
		for i: int in ([0, 1, 2, 0, 2, 3] if facing < 0.0 else [0, 2, 1, 0, 3, 2]):
			tool.set_normal(Vector3(facing, 0, 0))
			tool.add_vertex(corners[i])
	add.call(water.position.z, dry.position.z, water.position.y, water.position.y)
	add.call(dry.end.z, water.end.z, water.position.y, water.position.y)
	for i: int in STEPS:
		var a := -cos(PI * i / STEPS)
		var b := -cos(PI * (i + 1) / STEPS)
		var middle := dry.get_center().z
		add.call(middle + a * radius, middle + b * radius, spring + sqrt(1.0 - a * a) * radius, spring + sqrt(maxf(1.0 - b * b, 0.0)) * radius)
	var node := Blocks.add_mesh(self, id, tool.commit(), Vector3.ZERO)
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _sheet(id: String, size: Vector2, at: Vector3, facing: Basis, material: Material) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	var node := Blocks.add_mesh(self, id, quad, at)
	node.basis = facing
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A pane the player can tap, in a brass frame.
func _build_glass(side: String) -> void:
	var along_x := side in ["north", "south"]
	var out := -1.0 if side in ["north", "west"] else 1.0
	var middle := water.get_center()
	var wide := water.size.x if along_x else water.size.z
	var at := Vector3(middle.x, middle.y, water.position.z if out < 0.0 else water.end.z) if along_x \
			else Vector3(water.position.x if out < 0.0 else water.end.x, middle.y, middle.z)
	var size := Vector3(wide, water.size.y, GLASS) if along_x else Vector3(GLASS, water.size.y, wide)
	Blocks.add_shape(self, "Glass%sShape" % side.capitalize(), size + Vector3(0, 0.4, 0), at)
	if facts.get("see_out", false) and side == "west":
		return # The building's own windows are there.
	var pane := ShaderMaterial.new()
	pane.shader = PANE
	var mesh := QuadMesh.new()
	mesh.size = Vector2(wide, water.size.y)
	mesh.material = pane
	var node := Blocks.add_mesh(self, "Glass" + side.capitalize(), mesh, at)
	node.basis = Basis.looking_at(Vector3(0, 0, -out) if along_x else Vector3(-out, 0, 0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tap := Interactable.new()
	tap.name = "Tap" + side.capitalize()
	tap.prompt = "Tap the glass"
	tap.position = at
	add_child(tap)
	Blocks.add_shape(tap, "Shape", size + (Vector3(0, 0, 0.04) if along_x else Vector3(0.04, 0, 0)), Vector3.ZERO)
	tap.used.connect(_on_tapped)


func _on_tapped(player: Player) -> void:
	var from := player.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - player.camera.global_basis.z * Player.REACH, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var at := to_local(hit.get("position", from))
	Sounds.play(self, "button", at, -14.0, 0.55)
	startle(at)


func _show_crumbs() -> void:
	if morsels.is_empty():
		if _crumbs != null:
			_crumbs.hide()
		return
	if _crumbs == null:
		var bit := SphereMesh.new()
		bit.radius = 0.012
		bit.height = 0.024
		bit.radial_segments = 6
		bit.rings = 3
		bit.material = paint(Color(0.95, 0.62, 0.45))
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = bit
		many.instance_count = Morsel.BITES * 4
		_crumbs = MultiMeshInstance3D.new()
		_crumbs.multimesh = many
		_crumbs.custom_aabb = water
		add_child(_crumbs)
	_crumbs.show()
	var shown := 0
	for morsel: Morsel in morsels.slice(-4):
		for i: int in maxi(morsel.bites, 0):
			var spread := Vector3(sin(i * 2.4), sin(i * 1.7) * 0.6, cos(i * 2.4)) * (0.05 + 0.012 * i) * minf(0.4 + morsel.age * 0.3, 1.6)
			_crumbs.multimesh.set_instance_transform(shown, Transform3D(Basis.IDENTITY, morsel.at + spread))
			shown += 1
	_crumbs.multimesh.visible_instance_count = shown
