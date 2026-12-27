extends MoonSuitsProp
## The way down to the dust: a platform, a ramp, a lamp, and something to scrape boots on.

const SCRAPER := Vector3(0.68, 0.06, 0.62)
const GRAINS := 40

var _grains: MultiMeshInstance3D
var _speeds: Array[Vector3] = []
var _fall := -1.0
var _bulb: StandardMaterial3D
var _lamp: SpotLight3D
var _is_lit := true


func _ready() -> void:
	MoonSurfaceKit.show_painted(self, MoonSurfaceKit.meshes("yard")["Porch"], MoonSurfaceKit.paint(false, 0.45, -0.5))
	var name_words := words("STILLWATER", 0.085, Vector3(-1.32, 1.66, 0.488), INK, "sign")
	name_words.visibility_range_end = 30.0
	var under := words("STATION", 0.045, Vector3(-1.32, 1.55, 0.488), INK, "sign")
	under.visibility_range_end = 20.0
	var please := words("WATCH YOUR STEP", 0.055, Vector3(0, 0.012, 1.40), PALE, "sign")
	please.rotation.x = -PI / 2.0
	please.outline_size = 8
	please.outline_modulate = Color("2a2d2e")
	handle("Scrape your boots", Vector3(0.44, 0.24, 0.4), SCRAPER, func(_player: Player) -> void: _scrape())
	_bulb = bead(Vector3(-1.32, 1.955, 0.60), 0.05)
	_lamp = SpotLight3D.new()
	_lamp.position = Vector3(-1.32, 1.94, 0.62)
	_lamp.light_color = Color("ffe2b0")
	_lamp.light_energy = 2.4
	_lamp.spot_range = 7.0
	_lamp.spot_angle = 58.0
	_lamp.light_bake_mode = Light3D.BAKE_DISABLED
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 45.0
	add_child(_lamp)
	_lamp.basis = Basis.looking_at(Vector3(0.75, -1.0, 0.55), Vector3.UP)
	handle("Switch the porch lamp", Vector3(0.14, 0.26, 0.16), Vector3(-1.32, 1.18, 0.47), func(_player: Player) -> void: _switch(not _is_lit))
	rounded(Vector3(0.08, 0.13, 0.05), 0.012, Vector3(-1.32, 1.18, 0.475), ALUMINUM)
	box(Vector3(0.014, 0.05, 0.03), Vector3(-1.32, 1.18, 0.51), ORANGE)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Blocks.box_mesh(Vector3.ONE * 0.012, "#a5a29b r1")
	many.instance_count = GRAINS
	many.visible_instance_count = 0
	_grains = MultiMeshInstance3D.new()
	_grains.multimesh = many
	_grains.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(4, 3, 4))
	add_child(_grains)
	remember()
	_switch(true, true)
	set_process(false)
	MoonBase.outdoors(self)


func _switch(on: bool, quietly := false) -> void:
	_is_lit = on
	_lamp.visible = on
	light_up(_bulb, Color("ffe2b0"), 3.0 if on else 0.05)
	if not quietly:
		sound("moon_suits_click", Vector3(-1.3, 1.2, 0.5), -6.0)


## Out here it flies off in clean arcs, and nothing hangs in the air.
func _scrape() -> void:
	sound("moon_suits_brush", SCRAPER, -4.0, 0.8)
	_speeds.clear()
	for i: int in GRAINS:
		_speeds.append(Vector3(randf_range(-0.35, 0.35), randf_range(0.4, 1.3), randf_range(-0.2, 0.7)))
	_fall = 0.0
	_grains.multimesh.visible_instance_count = GRAINS
	var dust := get_parent().get_node_or_null(^"SuitsDust") as MoonSuitsDust
	if dust != null:
		dust.scraped = true
	set_process(true)


func _process(delta: float) -> void:
	_fall += delta
	for i: int in GRAINS:
		var at := SCRAPER + Vector3(0.012 * (i % 20) - 0.12, 0, 0) + _speeds[i] * _fall + Vector3.DOWN * 0.5 * MoonBase.GRAVITY * _fall * _fall
		at.y = maxf(at.y, 0.008)
		_grains.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	if _fall > 3.2:
		_grains.multimesh.visible_instance_count = 0
		set_process(false)


func capture() -> bool:
	return _is_lit


func restore(state: Variant) -> void:
	_switch(bool(state), true)
