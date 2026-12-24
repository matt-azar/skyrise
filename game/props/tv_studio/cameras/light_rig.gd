class_name LightRig
extends Prop
## Every lamp over studio A, and the dimmers behind them. The lighting desk is
## one way to work it: `use_preset`, `set_level` and the rest work from anywhere.
##
## Most of the lamps only glow. Six real spotlights do the lighting, one for each
## group, and only the key light casts shadows.

signal changed

const GROUPS: Array[StringName] = [&"key", &"fill", &"back", &"set", &"weather", &"house"]
const TITLES: Array[String] = ["Key", "Fill", "Back", "Set", "Weather", "House"]
const TINT_TITLES: Array[String] = ["Cream", "Dusk", "Gold", "Teal", "Night"]
const TINTS: Array[Color] = [Color("#fff0d4"), Color("#ff8a3c"), Color("#ffc45a"), Color("#4fc4c4"), Color("#5a7ce8")]
## Levels in the order of GROUPS, the set's color, whether key and fill are
## patched to the interview corner, and seconds to get there.
const PRESETS: Array[Dictionary] = [
	{"title": "Evening Edition", "levels": [0.85, 0.55, 0.65, 0.75, 0.6, 0.35], "tint": 1, "corner": false, "seconds": 2.5},
	{"title": "Weather", "levels": [0.2, 0.15, 0.3, 0.45, 1.0, 0.2], "tint": 4, "corner": false, "seconds": 2.0},
	{"title": "Interview", "levels": [0.85, 0.6, 0.25, 0.35, 0.15, 0.45], "tint": 2, "corner": true, "seconds": 3.0},
	{"title": "Blackout", "levels": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "tint": -1, "corner": false, "seconds": 0.8},
	{"title": "Six O'Clock", "levels": [0.4, 0.2, 1.0, 1.0, 0.1, 0.0], "tint": 1, "corner": false, "seconds": 11.0},
]
const SIX := 4
const CHAIR := Vector3(17.95, 1.2, 9.3)
const PIPE := 7.0 # Metres above the studio floor.
## The real lights: energy at full, half-angle, range, and where each hangs and
## points. Key and fill can also be patched to the interview corner.
const BEAMS: Dictionary[StringName, Dictionary] = {
	&"key": {"energy": 40.0, "angle": 21.0, "reach": 14.0, "from": Vector3(10.2, 6.5, 6.6), "to": Vector3(17.4, 1.2, 10.0), "corner_from": Vector3(4.2, 6.5, 7.2), "corner_to": Vector3(0.0, 0.8, 9.5)},
	&"fill": {"energy": 17.0, "angle": 26.0, "reach": 14.0, "from": Vector3(10.8, 6.5, 13.0), "to": Vector3(17.4, 1.2, 10.0), "corner_from": Vector3(4.2, 6.5, 12.0), "corner_to": Vector3(0.0, 0.8, 9.5)},
	&"back": {"energy": 22.0, "angle": 24.0, "reach": 9.0, "from": Vector3(19.3, 6.6, 11.6), "to": Vector3(17.2, 1.0, 9.9)},
	&"set": {"energy": 34.0, "angle": 48.0, "reach": 10.0, "from": Vector3(15.2, 6.7, 10.0), "to": Vector3(19.4, 1.7, 10.0)},
	&"weather": {"energy": 60.0, "angle": 27.0, "reach": 10.0, "from": Vector3(2.0, 6.5, 9.9), "to": Vector3(2.8, 1.5, 14.8)},
	&"house": {"energy": 22.0, "angle": 58.0, "reach": 13.0, "from": Vector3(2.0, 6.7, 9.4), "to": Vector3(0.6, 0.0, 9.7)},
}
## Every hanging lamp: kind, group, where on the pipes, and what it points at.
## Groups ending in "2" are the corner's half of a patched group.
const FIXTURES: Array[Array] = [
	["fresnel", &"key", 10.2, 6.6, CHAIR], ["fresnel", &"key", 10.2, 7.6, Vector3(16.5, 1.1, 9.0)], ["fresnel", &"key", 12.4, 6.0, Vector3(16.6, 1.0, 11.0)],
	["fresnel", &"key2", 4.2, 7.2, Vector3(0, 0.8, 9.0)], ["fresnel", &"key2", 4.2, 8.2, Vector3(0, 0.8, 10.0)],
	["scoop", &"fill", 10.8, 13.0, CHAIR], ["scoop", &"fill", 12.4, 13.4, CHAIR], ["scoop", &"fill2", 4.2, 12.0, Vector3(0, 0.8, 9.5)],
	["fresnel", &"back", 19.2, 8.4, Vector3(16.0, 1.0, 9.6)], ["fresnel", &"back", 19.2, 10.0, CHAIR], ["fresnel", &"back", 19.2, 11.6, Vector3(16.0, 1.0, 10.4)],
	["scoop", &"set", 15.2, 6.9, Vector3(19.5, 1.8, 7.2)], ["scoop", &"set", 15.2, 8.5, Vector3(19.5, 1.8, 8.8)], ["scoop", &"set", 15.2, 10.0, Vector3(19.5, 1.8, 10.4)],
	["scoop", &"set", 15.2, 11.6, Vector3(19.5, 1.8, 12.0)], ["fresnel", &"set", 17.4, 6.6, Vector3(19.5, 1.5, 7.0)], ["fresnel", &"set", 17.4, 13.0, Vector3(19.5, 1.5, 12.6)],
	["fresnel", &"weather", 2.0, 9.9, Vector3(2.0, 1.5, 14.8)], ["fresnel", &"weather", 4.2, 9.9, Vector3(3.4, 1.5, 14.8)], ["scoop", &"weather", 6.4, 11.4, Vector3(4.2, 1.6, 14.8)],
	["scoop", &"weather", -0.2, 11.4, Vector3(1.4, 1.6, 14.8)], ["fresnel", &"weather", -0.2, 12.9, Vector3(2.8, 1.2, 14.8)],
	["scoop", &"house", 2.0, 8.0, Vector3(0.4, 0, 8.4)], ["scoop", &"house", -0.2, 9.5, Vector3(-0.4, 0, 9.5)], ["scoop", &"house", 8.6, 10.6, Vector3(9.4, 0, 10.6)],
	["scoop", &"house", 6.4, 8.4, Vector3(6.2, 0, 9.0)], ["scoop", &"house", 13.0, 10.0, Vector3(13.0, 0, 10.2)],
	["fresnel", &"", 13.0, 12.4, Vector3(14.0, 0, 12.0)], ["fresnel", &"", 6.4, 13.2, Vector3(5.5, 0, 12.0)], ["fresnel", &"", 17.4, 9.2, Vector3(17.0, 0, 9.6)], ["fresnel", &"", 8.6, 7.6, Vector3(10.5, 0, 8.0)],
]
const HANG := 0.34
const GLOW_SHADER := "shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 glow;
void vertex() { glow = COLOR.rgb; }
void fragment() {
	float away = length(UV - 0.5) * 2.0;
	float rings = 0.82 + 0.18 * sin(away * 44.0);
	float hot = exp(-away * away * 3.2);
	vec3 glass = vec3(0.05, 0.055, 0.065) * (0.7 + 0.5 * rings);
	ALBEDO = glass + glow * mix(0.3 * rings, 1.0, hot);
}"

## Where each fader stands. `goals` is where it is heading.
var levels: Dictionary[StringName, float] = {}
var goals: Dictionary[StringName, float] = {}
var master := 1.0
var master_goal := 1.0
var tint := 1
var corner := false
## The preset in use, or -1 once a fader has been moved.
var preset := 0

var _speeds: Dictionary[StringName, float] = {}
var _burning: Dictionary[StringName, float] = {}
var _beams: Dictionary[StringName, SpotLight3D] = {}
var _lens: MultiMesh
var _patched := 0.0 # 0 is the news desk, 1 the corner.
var _hue := TINTS[1]
var _hum: AudioStreamPlayer3D
var _settled := false


## The rig on this floor, or null while there is none.
static func of(from: Node) -> LightRig:
	return from.get_tree().get_first_node_in_group(&"tv_light_rig") as LightRig


func _enter_tree() -> void:
	add_to_group(&"tv_light_rig")


func _ready() -> void:
	remember()
	for i: int in GROUPS.size():
		var level: float = PRESETS[0].levels[i]
		levels[GROUPS[i]] = level
		goals[GROUPS[i]] = level
		_burning[GROUPS[i]] = level
	_hang()
	for group: StringName in BEAMS:
		var spot := SpotLight3D.new()
		spot.name = String(group).capitalize()
		spot.spot_range = BEAMS[group].reach
		spot.spot_angle = BEAMS[group].angle
		spot.spot_angle_attenuation = 1.4
		spot.spot_attenuation = 0.7
		spot.light_specular = 0.35
		spot.light_cull_mask = 0xFFFFF & ~TvNet.OUTDOORS
		spot.light_bake_mode = Light3D.BAKE_DISABLED
		spot.shadow_enabled = group == &"key"
		spot.shadow_blur = 1.6
		spot.shadow_bias = 0.04
		add_child(spot)
		_beams[group] = spot
	_hum = loop("loop_tv_lamps", at_floor(Vector3(8, 6.6, 10)), -30.0, 26.0)
	_hum.unit_size = 8.0
	_hum.play()
	_shine()


func capture() -> Variant:
	var now := {}
	for group: StringName in GROUPS:
		now[String(group)] = goals[group]
	return {"levels": now, "master": master_goal, "tint": tint, "corner": corner, "preset": preset}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	for group: StringName in GROUPS:
		goals[group] = clampf((saved.levels as Dictionary).get(String(group), 0.5), 0.0, 1.0)
		levels[group] = goals[group]
		_burning[group] = goals[group] * float(saved.master)
	master_goal = clampf(saved.master, 0.0, 1.0)
	master = master_goal
	tint = clampi(int(saved.tint), 0, TINTS.size() - 1)
	corner = bool(saved.corner)
	preset = int(saved.preset)
	_patched = 1.0 if corner else 0.0
	_hue = TINTS[tint]
	_settled = false
	_shine()
	changed.emit()


## Slides every fader to a preset.
func use_preset(which: int) -> void:
	var chosen := PRESETS[which]
	var seconds: float = chosen.seconds
	for i: int in GROUPS.size():
		var group := GROUPS[i]
		goals[group] = chosen.levels[i]
		_speeds[group] = absf(goals[group] - levels[group]) / seconds
	master_goal = 1.0
	_speeds[&"master"] = absf(1.0 - master) / seconds
	if chosen.tint >= 0:
		tint = chosen.tint
	corner = chosen.corner
	preset = which
	_settled = false
	sound("tv_dimmer", at_floor(Vector3(6, 5.5, 8)), -14.0, 0.8 if which == SIX else 1.0)
	changed.emit()
	if which == SIX:
		_find_the_chair()


## Moves one fader by hand. `group` may also be "master".
func set_level(group: StringName, level: float) -> void:
	level = clampf(level, 0.0, 1.0)
	if group == &"master":
		master = level
		master_goal = level
	else:
		levels[group] = level
		goals[group] = level
	preset = -1
	_settled = false
	changed.emit()


func level_of(group: StringName) -> float:
	return master if group == &"master" else levels[group]


func set_tint(which: int) -> void:
	tint = posmod(which, TINTS.size())
	_settled = false
	changed.emit()


func set_corner(now: bool) -> void:
	corner = now
	_settled = false
	changed.emit()


## How brightly a group burns now, from 0 to 1, with the master's share.
func brightness(group: StringName) -> float:
	return _burning[group]


## A place given from the studio's floor, in the rig's own space.
func at_floor(place: Vector3) -> Vector3:
	return place - Vector3(position.x, 4.0, position.z)


## Six o'clock comes, and the follow spot turns to the news desk with nobody
## behind it.
func _find_the_chair() -> void:
	await get_tree().create_timer(PRESETS[SIX].seconds - 2.0, false).timeout
	if preset != SIX:
		return
	for lamp_prop: Node in get_tree().get_nodes_in_group(&"tv_follow_spot"):
		(lamp_prop as AimLamp).find(to_global(at_floor(CHAIR)))


func _process(delta: float) -> void:
	if _settled:
		return
	_settled = true
	for group: StringName in GROUPS:
		levels[group] = _toward(levels[group], goals[group], _speeds.get(group, 1.0), delta)
	master = _toward(master, master_goal, _speeds.get(&"master", 1.0), delta)
	_patched = _toward(_patched, 1.0 if corner else 0.0, 0.9, delta)
	var ease_in := 1.0 - exp(-6.0 * delta) # A filament takes a moment.
	for group: StringName in GROUPS:
		var wanted := levels[group] * master
		_burning[group] = lerpf(_burning[group], wanted, ease_in)
		if absf(_burning[group] - wanted) < 0.002:
			_burning[group] = wanted
		else:
			_settled = false
	_hue = _hue.lerp(TINTS[tint], 1.0 - exp(-3.0 * delta))
	if absf(_hue.r - TINTS[tint].r) + absf(_hue.g - TINTS[tint].g) + absf(_hue.b - TINTS[tint].b) > 0.01:
		_settled = false
	_shine()


func _toward(now: float, goal: float, speed: float, delta: float) -> float:
	if is_equal_approx(now, goal):
		return goal
	_settled = false
	return move_toward(now, goal, maxf(speed, 0.02) * delta)


## Sets the real lights and the lenses from what each dimmer gives.
func _shine() -> void:
	# While the patch changes over, both halves dip dark for a moment.
	var here := maxf(1.0 - _patched * 2.0, 0.0)
	var there := maxf(_patched * 2.0 - 1.0, 0.0)
	var total := 0.0
	for group: StringName in BEAMS:
		var beam := BEAMS[group]
		var spot := _beams[group]
		var amount := _burning[group]
		total += amount
		if beam.has("corner_from"):
			var moved := _patched > 0.5
			amount *= there if moved else here
			_aim(spot, beam.corner_from if moved else beam.from, beam.corner_to if moved else beam.to)
		else:
			_aim(spot, beam.from, beam.to)
		spot.visible = amount > 0.004
		spot.light_energy = amount * amount * float(beam.energy)
		spot.light_color = _hue if group == &"set" else warmth(amount)
	for i: int in FIXTURES.size():
		var name_of := String(FIXTURES[i][1])
		var amount := 0.0
		if not name_of.is_empty():
			var patched := name_of.ends_with("2")
			var group := StringName(name_of.trim_suffix("2"))
			amount = _burning[group]
			if group == &"key" or group == &"fill":
				amount *= there if patched else here
			var color := _hue if group == &"set" else warmth(amount)
			_lens.set_instance_color(i, color * (amount * amount * 3.6 + amount * 0.5))
		else:
			_lens.set_instance_color(i, Color.BLACK)
	_hum.volume_db = -46.0 + 17.0 * clampf(total / 3.0, 0.0, 1.0)


## Lamps glow orange when dim and near white when full.
static func warmth(amount: float) -> Color:
	return Color("#ff9a4a").lerp(Color("#fff0dc"), smoothstep(0.0, 0.85, amount))


func _aim(spot: SpotLight3D, from: Vector3, to: Vector3) -> void:
	spot.position = at_floor(from)
	spot.basis = Basis.looking_at(to - from)


## Hangs the lamps: a clamp and yoke that turn, a can that tilts, and a lens.
func _hang() -> void:
	var sets: Dictionary[String, Array] = {"tv_fix_yoke": [], "tv_fix_yoke_wide": [], "tv_fix_fresnel": [], "tv_fix_scoop": []}
	var lenses: Array[Transform3D] = []
	for fixture: Array in FIXTURES:
		var kind := String(fixture[0])
		var wide := kind == "scoop"
		var top := at_floor(Vector3(fixture[2], PIPE, fixture[3]))
		var axis := top + Vector3.DOWN * (HANG + (0.02 if wide else 0.0))
		var way := at_floor(fixture[4]) - axis
		var turn := Basis(Vector3.UP, atan2(-way.x, -way.z))
		var can := Transform3D(turn * Basis(Vector3.RIGHT, atan2(way.y, Vector2(way.x, way.z).length())), axis)
		sets["tv_fix_yoke_wide" if wide else "tv_fix_yoke"].append(Transform3D(turn, top))
		sets["tv_fix_" + kind].append(can)
		lenses.append(can * Transform3D(Basis.from_scale(Vector3.ONE * (1.25 if wide else 1.0)), Vector3(0, 0, -0.02 if wide else -0.182)))
	for kind: String in sets:
		_crowd(TvParts.mesh(kind), sets[kind])
	var glass := ShaderMaterial.new()
	glass.shader = Shader.new()
	glass.shader.code = GLOW_SHADER
	var pane := ArrayMesh.new()
	pane.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _disc(0.108))
	pane.surface_set_material(0, glass)
	_lens = _crowd(pane, lenses, true)


func _crowd(mesh: Mesh, places: Array, colored := false) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = colored
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return many


## A round pane facing -Z, with its middle at the middle of its texture.
static func _disc(radius: float) -> Array:
	var points := PackedVector3Array([Vector3.ZERO])
	var normals := PackedVector3Array([Vector3.FORWARD])
	var spots := PackedVector2Array([Vector2(0.5, 0.5)])
	var indices := PackedInt32Array()
	for i: int in 25:
		var way := Vector2.from_angle(TAU * i / 24.0)
		points.append(Vector3(way.x, way.y, 0) * radius)
		normals.append(Vector3.FORWARD)
		spots.append(Vector2(0.5, 0.5) + way * 0.5)
		if i > 0:
			indices.append_array([0, i, i + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = spots
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays
