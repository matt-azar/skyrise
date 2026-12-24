class_name AirportXray
extends Prop
## The checkpoint's X-ray machine. Whatever the player carries goes in at -X, and the
## screen shows what is really in it. Run empty, it finds something anyway.

const LONG := 3.0
const BELT := 0.72 # Height of the belt.
const TUNNEL := Vector3(1.15, 0.62, 0.78)
const SPEED := 0.36
const SCREEN := Vector2i(384, 256)
const GHOSTS: Array[String] = ["umbrella", "bell", "key", "flower", "umbrella"]

var _belt: ShaderMaterial
var _gone := 0.0
var _riding: Held
var _at := 0.0
var _feed: Interactable
var _back: Interactable
var _view: SubViewport
var _stage: Node3D
var _slide: Node3D
var _ghost := 0
var _hum: AudioStreamPlayer3D
var _tints: Dictionary[String, ShaderMaterial] = {}
var _screen: StandardMaterial3D


func _ready() -> void:
	_build()
	_build_screen()
	_hum = loop("loop_airport_carousel", Vector3(0, 0.5, 0), -16.0, 12.0)
	_hum.pitch_scale = 1.5
	_feed = handle("Run the belt", Vector3(0.85, 0.32, 0.62), Vector3(-LONG / 2.0 + 0.46, BELT + 0.12, 0), _start)
	_back = handle("Take it back", Vector3(0.85, 0.4, 0.62), Vector3(LONG / 2.0 - 0.46, BELT + 0.15, 0), _take)
	_back.enabled = false


func _build() -> void:
	_belt = ShaderMaterial.new()
	_belt.shader = load("res://game/props/airport/belt.gdshader") as Shader
	_belt.set_shader_parameter(&"kind", 2)
	_belt.set_shader_parameter(&"width", 0.58)
	part(AirportKit.sweep(PackedVector2Array([Vector2(-0.29, BELT), Vector2(0.29, BELT)]),
			PackedVector3Array([Vector3(-LONG / 2.0 + 0.04, 0, 0), Vector3(LONG / 2.0 - 0.04, 0, 0)]), _belt), Vector3.ZERO)
	var weld := Office80Weld.new()
	var shell := "#c9c5b6 r0.5"
	for side: float in [-1.0, 1.0]:
		weld.box(Vector3(LONG, 0.13, 0.05), Vector3(0, BELT - 0.045, side * 0.315), AirportKit.STEEL)
		for end: float in [-1.0, 1.0]:
			weld.box(Vector3(0.06, BELT - 0.1, 0.06), Vector3(end * (LONG / 2.0 - 0.12), (BELT - 0.1) / 2.0, side * 0.29), AirportKit.STEEL)
		weld.box(Vector3(TUNNEL.x, TUNNEL.y, 0.07), Vector3(0, BELT + TUNNEL.y / 2.0 - 0.02, side * (TUNNEL.z / 2.0 - 0.035)), shell)
		weld.box(Vector3(TUNNEL.x * 0.8, 0.05, 0.006), Vector3(0, BELT + 0.42, side * (TUNNEL.z / 2.0 + 0.001)), AirportKit.YELLOW)
	weld.box(Vector3(TUNNEL.x, 0.08, TUNNEL.z), Vector3(0, BELT + TUNNEL.y, 0), shell, Vector3.ZERO, 0.02)
	weld.box(Vector3(TUNNEL.x, BELT - 0.06, TUNNEL.z - 0.08), Vector3(0, (BELT - 0.06) / 2.0, 0), shell)
	weld.box(Vector3(0.1, 0.52, 0.1), Vector3(0.1, BELT + TUNNEL.y + 0.26, 0.0), AirportKit.DARK)
	weld.box(Vector3(0.62, 0.46, 0.4), Vector3(0.1, BELT + TUNNEL.y + 0.32, 0.03), "#b9b4a4 r0.6", Vector3.ZERO, 0.03)
	part(weld.done(), Vector3.ZERO).name = "Machine"
	Blocks.add_shape(self, "Bed", Vector3(LONG, BELT + 0.02, 0.68), Vector3(0, (BELT + 0.02) / 2.0, 0))
	Blocks.add_shape(self, "Tunnel", Vector3(TUNNEL.x, TUNNEL.y + 0.62, TUNNEL.z), Vector3(0, BELT + (TUNNEL.y + 0.62) / 2.0, 0))
	for end: float in [-1.0, 1.0]:
		for i: int in 6:
			box(Vector3(0.005, 0.52, 0.108), Vector3(end * (TUNNEL.x / 2.0 - 0.02 - (i % 2) * 0.008), BELT + 0.28, -0.275 + i * 0.11), AirportKit.RUBBER)
	words("NOTHING TO DECLARE IS ALSO A DECLARATION", 0.034, Vector3(0, BELT + 0.42, TUNNEL.z / 2.0 + 0.006), Color("121212"), "sign")


## The screen shows a small world of its own, seen from above on pale glass.
func _build_screen() -> void:
	_view = SubViewport.new()
	_view.size = SCREEN
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("dfe9e2")
	_view.add_child(air)
	_stage = Node3D.new()
	_view.add_child(_stage)
	_slide = Node3D.new()
	_stage.add_child(_slide)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 0.62
	eye.position = Vector3(0, 2, 0)
	eye.rotation.x = -PI / 2.0
	_view.add_child(eye)
	_screen = StandardMaterial3D.new()
	_screen.albedo_color = Color.BLACK
	_screen.roughness = 0.2
	_screen.emission_enabled = true
	_screen.emission_texture = _view.get_texture()
	_screen.emission_energy_multiplier = 0.85
	var glass := part(QuadMesh.new(), Vector3(0.1, BELT + TUNNEL.y + 0.33, 0.236))
	(glass.mesh as QuadMesh).size = Vector2(0.5, 0.335)
	glass.material_override = _screen


func is_busy() -> bool:
	return _at > 0.0


func _start(player: Player) -> void:
	if is_busy() or _riding != null:
		return
	for old: Node in _slide.get_children():
		_slide.remove_child(old)
		old.queue_free()
	var item := Hands.of(player).give() if Hands.carried(self) != null else null
	_riding = item
	if item != null:
		add_child(item)
		Blocks.light_from_probes(item)
		_film(item)
	else:
		_film_ghost()
	_at = 0.001
	_feed.enabled = false
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sound("airport_carousel_start", Vector3(0, 0.5, 0), -16.0, 1.6)
	_hum.play()
	_place()


## Builds the picture: the outside of the thing faintly, and everything in it.
func _film(item: Held) -> void:
	var shell := Node3D.new()
	_slide.add_child(shell)
	AirportKit.trace(item, shell, _through.bind(0.28 if item is AirportCase else 0.75))
	if item is AirportCase:
		var inside := AirportContents.new()
		inside.fill((item as AirportCase).which())
		var copy := Node3D.new()
		_slide.add_child(copy)
		AirportKit.trace(inside, copy, _through.bind(0.8))
		inside.free()
		shell.rotation.y = 0.0


func _film_ghost() -> void:
	var weld := Office80Weld.new()
	match GHOSTS[_ghost % GHOSTS.size()]:
		"umbrella":
			weld.lathe([Vector2(0.004, 0), Vector2(0.034, 0.06), Vector2(0.012, 0.4), Vector2(0.004, 0.46)], Vector3(-0.23, 0, 0), "#b8643a", Vector3(0, 0, -90))
			weld.tube(PackedVector3Array([Vector3(-0.3, 0, 0), Vector3(0.26, 0, 0), Vector3(0.3, 0, 0.03), Vector3(0.27, 0, 0.06)]), 0.007, AirportKit.STEEL)
			for i: int in 5:
				weld.tube(PackedVector3Array([Vector3(-0.2, 0, 0), Vector3(0.1, 0, (i - 2) * 0.012)]), 0.0015, AirportKit.STEEL)
		"bell":
			weld.lathe([Vector2(0.075, 0), Vector2(0.06, 0.02), Vector2(0.045, 0.09), Vector2(0.02, 0.12), Vector2(0, 0.122)], Vector3(-0.06, 0, 0), AirportKit.STEEL, Vector3(0, 0, -90))
			weld.cylinder(0.014, 0.14, Vector3(0.13, 0, 0), "#b8643a", Vector3(0, 0, 90))
			weld.add(Shapes.sphere(Vector3.ONE * 0.026, Blocks.material(AirportKit.STEEL), 12), Vector3(-0.045, 0, 0.02))
		"key":
			weld.tube(PackedVector3Array([Vector3(-0.1, 0, 0), Vector3(0.26, 0, 0)]), 0.012, AirportKit.STEEL)
			var bow := PackedVector3Array()
			for i: int in 21:
				bow.append(Vector3(-0.17 + cos(TAU * i / 20.0) * 0.07, 0, sin(TAU * i / 20.0) * 0.055))
			weld.tube(bow, 0.011, AirportKit.STEEL)
			for i: int in 3:
				weld.box(Vector3(0.018, 0.012, 0.05 + 0.02 * (i % 2)), Vector3(0.18 + i * 0.032, 0, 0.03), AirportKit.STEEL)
		"flower":
			weld.tube(PackedVector3Array([Vector3(-0.1, 0, 0), Vector3(0.05, 0, 0.015), Vector3(0.25, 0, -0.01)]), 0.004, "#3f7a46")
			for i: int in 9:
				var a := TAU * i / 9.0
				weld.add(Shapes.sphere(Vector3(0.075, 0.01, 0.034), Blocks.material("#c08a5a"), 10), Vector3(-0.13 + cos(a) * 0.045, 0, sin(a) * 0.045), Vector3(0, -rad_to_deg(a), 0))
			weld.add(Shapes.sphere(Vector3(0.1, 0.01, 0.03), Blocks.material("#3f7a46"), 10), Vector3(0.1, 0, 0.04), Vector3(0, 35, 0))
	_ghost += 1
	var plain := MeshInstance3D.new()
	plain.mesh = weld.done()
	var copy := Node3D.new()
	_slide.add_child(copy)
	AirportKit.trace(plain, copy, _through.bind(0.8))
	plain.free()


## The machine's own colors: blue for metal, green for plastic, orange for the rest.
func _through(material: Material, thickness: float) -> Material:
	var tint := "orange"
	var solid := material as StandardMaterial3D
	if solid != null and solid.metallic > 0.3:
		tint = "blue"
	elif solid != null and (solid.roughness < 0.45 or solid.albedo_color.g > solid.albedo_color.r * 1.05):
		tint = "green"
	var key := "%s %.2f" % [tint, thickness]
	if not _tints.has(key):
		var film := ShaderMaterial.new()
		film.shader = load("res://game/props/airport/xray.gdshader") as Shader
		film.set_shader_parameter(&"tint", {"orange": Color(0.95, 0.55, 0.18), "blue": Color(0.10, 0.22, 0.62), "green": Color(0.25, 0.62, 0.30)}[tint])
		film.set_shader_parameter(&"thickness", thickness)
		_tints[key] = film
	return _tints[key]


func _process(delta: float) -> void:
	if _riding == null and not is_busy():
		var held := Hands.carried(self)
		var prompt := "Run the belt" if held == null else "Put the %s on the belt" % held.title.to_lower()
		if _feed.prompt != prompt:
			_feed.prompt = prompt
		return
	if _at <= 0.0:
		return
	_at += delta * SPEED
	_gone += delta * SPEED
	_belt.set_shader_parameter(&"gone", _gone)
	_place()
	if _at >= LONG - 0.9:
		_at = 0.0
		_hum.stop()
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_feed.enabled = _riding == null
		_back.enabled = _riding != null
		if _riding != null:
			_back.prompt = "Take the " + _riding.title.to_lower()
			fact("airport_xray")
		else:
			Captions.say(self, "Nothing comes out.")


## The thing and its picture move together.
func _place() -> void:
	var x := -LONG / 2.0 + 0.45 + _at
	if _riding != null:
		_riding.transform = Transform3D(Basis.IDENTITY, Vector3(x, BELT + 0.004, 0))
	_slide.position.x = x * 1.15


func _take(player: Player) -> void:
	if _riding == null:
		return
	var item := _riding
	_riding = null
	_back.enabled = false
	_feed.enabled = true
	remove_child(item)
	Hands.of(player).take(item)
