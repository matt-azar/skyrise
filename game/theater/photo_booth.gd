class_name PhotoBooth
extends Prop
## Four flashes and a strip of pictures. The booth photographs whoever sits
## down, and by the fourth picture it is not only them.
##
## Its shell comes from the prop's boxes. The sitter faces +X, toward the glass.

const GLASS := Vector3(0.352, 1.2, 0)
const STOOL := Vector3(-0.42, 0.5, 0)
const SLOT := Vector3(0.66, 1.02, 0.455)
const COUNT := 3
const FRAMES := 4
const DRYING := 4.0

var stool: PhotoBoothStation
var strip: Image

var _viewport: SubViewport
var _sitter: PhotoSitter
var _stranger: PhotoSitter
var _flash: OmniLight3D
var _bulb: StandardMaterial3D
var _count: Label3D
var _curtain: Node3D
var _drawn := 0.0
var _slot: Interactable
var _pinned: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_build_camera()
	_build_glass()
	_build_curtain()
	stool = PhotoBoothStation.new()
	stool.name = "Stool"
	stool.booth = self
	stool.position = Vector3(-0.3, 0.95, 0.3)
	add_child(stool)
	lamp(Vector3(-0.1, 1.86, 0.0), Color(1.0, 0.86, 0.66), 0.8, 1.7).light_specular = 0.0
	for line: Array in [["PHOTOGRAPHS", 0.13, 0.0, 2.17, 0.463], ["4 POSES", 0.09, 0.65, 1.635, 0.434], ["WAIT FOR ALL FOUR", 0.027, 0.65, 1.545, 0.434]]:
		words(line[0], line[1], Vector3(line[2], line[3], line[4]), Color(0.33, 0.04, 0.04), "deco")
	_slot = handle("Take the pictures", Vector3(0.14, 0.26, 0.08), SLOT, _take)
	_slot.enabled = false
	_slot.hide()
	Blocks.light_from_probes(self)
	_sitter.hide()
	_stranger.hide()


func _build_camera() -> void:
	_viewport = SubViewport.new()
	_viewport.size = PhotoStrip.FRAME * 2
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var lens := Camera3D.new()
	lens.fov = 42.0
	lens.near = 0.05
	lens.far = 3.0
	lens.cull_mask = 1 | (1 << (Theater.ONLY_ON_FILM - 1))
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color.WHITE
	air.ambient_light_energy = 0.3
	air.adjustment_enabled = true
	air.adjustment_saturation = 0.0
	lens.environment = air
	_viewport.add_child(lens)
	lens.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI / 2.0), GLASS)
	_sitter = PhotoSitter.new(false)
	_sitter.position = STOOL + Vector3.UP * 0.09
	_sitter.rotation.y = PI / 2.0
	add_child(_sitter)
	_stranger = PhotoSitter.new(true)
	_stranger.position = STOOL + Vector3(-0.2, 0.15, -0.17)
	_stranger.rotation.y = PI / 2.0
	add_child(_stranger)
	_flash = lamp(GLASS + Vector3(-0.03, 0.3, 0.0), Color(1.0, 0.97, 0.92), 0.0, 3.0)
	_flash.hide()


func _build_glass() -> void:
	var picture := StandardMaterial3D.new()
	picture.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	picture.albedo_texture = _viewport.get_texture()
	picture.albedo_color = Color(0.5, 0.47, 0.42)
	picture.uv1_scale = Vector3(-1, 1, 1) # A mirror, not a window.
	picture.uv1_offset = Vector3(1, 0, 0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.27, 0.342)
	quad.material = picture
	var pane := part(quad, GLASS + Vector3(-0.004, 0, 0))
	pane.rotation.y = -PI / 2.0
	for y: float in [-1.0, 1.0]:
		box(Vector3(0.02, 0.022, 0.314), GLASS + Vector3(-0.006, y * 0.182, 0), "brass")
	for z: float in [-1.0, 1.0]:
		box(Vector3(0.02, 0.386, 0.022), GLASS + Vector3(-0.006, 0, z * 0.146), "brass")
	_bulb = Blocks.paint("#fff3dc").duplicate()
	_bulb.emission_enabled = true
	_bulb.emission = Color(1.0, 0.95, 0.85)
	_bulb.emission_energy_multiplier = 0.25
	for z: float in [-0.225, 0.225]: # Frosted panels where the flash is.
		var panel := box(Vector3(0.012, 0.36, 0.1), GLASS + Vector3(-0.004, 0, z), "metal")
		panel.material_override = _bulb
	_count = words("", 0.1, GLASS + Vector3(-0.02, 0.265, 0), Color(1.0, 0.55, 0.2), "deco")
	_count.rotation.y = -PI / 2.0
	var note := words("LOOK HERE", 0.022, GLASS + Vector3(-0.004, -0.225, 0), Color(0.9, 0.8, 0.6), "deco")
	note.rotation.y = -PI / 2.0


## Heavy cloth on a rail across the way in. It closes behind the sitter.
func _build_curtain() -> void:
	const FOLDS := 9
	const WIDE := 1.2
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in FOLDS * 10 + 1:
		var along := i / (FOLDS * 10.0)
		var angle := along * FOLDS * TAU
		var normal := Vector3(-cos(angle) * 0.02 * FOLDS * TAU / WIDE, 0, 1).normalized()
		for y: float in [0.62, 1.93]:
			tool.set_normal(normal)
			tool.add_vertex(Vector3(along * WIDE, y, sin(angle) * 0.02))
	for i: int in FOLDS * 10:
		for index: int in [0, 1, 2, 2, 1, 3]:
			tool.add_index(i * 2 + index)
	var cloth := tool.commit()
	var both := Blocks.material("velvet_red").duplicate() as StandardMaterial3D
	both.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.surface_set_material(0, both)
	_curtain = pivot(Vector3(-0.88, 0, 0.4))
	part(cloth, Vector3.ZERO, _curtain)
	cylinder(0.011, 1.24, Vector3(-0.27, 1.94, 0.4), "brass").rotation.z = PI / 2.0
	_curtain.scale.x = 0.24


func _process(delta: float) -> void:
	var sitting := stool.player != null
	var wanted := 1.0 if sitting or _busy else 0.0
	if _drawn != wanted:
		_drawn = move_toward(_drawn, wanted, delta / 0.8)
		_curtain.scale.x = lerpf(0.24, 1.0, smoothstep(0.0, 1.0, _drawn))
	if sitting:
		_sitter.head.rotation = Vector3(-stool.pose.y * 0.5, stool.pose.x * 0.9, -stool.lean * 0.18)
		_sitter.head.position = PhotoSitter.HEAD + Vector3(stool.lean * 0.05, 0, 0)
		_sitter.body.rotation.z = -stool.lean * 0.1


## Someone sat down, or got up.
func occupied(yes: bool) -> void:
	sound("curtain", Vector3(-0.3, 1.4, 0.4), -14.0, 1.7)
	_sitter.visible = yes
	if yes:
		stool.player.camera.set_cull_mask_value(Theater.ONLY_ON_FILM, false)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if yes else SubViewport.UPDATE_DISABLED


func shoot() -> void:
	if _busy:
		return
	if _slot.enabled:
		Captions.say(self, "The last strip is still in the slot outside.")
		return
	_busy = true
	sound("switch", GLASS, -10.0)
	strip = PhotoStrip.blank()
	for frame: int in FRAMES:
		for left: int in range(COUNT if frame == 0 else COUNT - 1, 0, -1):
			_count.text = str(left)
			sound("tile", GLASS, -16.0)
			await _wait(0.8)
		_count.text = ""
		await _expose(frame)
		await _wait(0.5)
	sound("printer", Vector3(0.66, 1, 0.3), -8.0)
	if stool.player != null:
		Captions.say(self, "Developing. Your pictures come out on the front of the booth.")
	await _wait(DRYING)
	_busy = false
	_deliver()


## Ends with the booth, so a floor can be left while pictures are being taken.
func _wait(seconds: float) -> void:
	var clock := create_tween()
	clock.tween_interval(seconds)
	await clock.finished


## Getting up early leaves an empty stool, except in the last picture.
func _expose(frame: int) -> void:
	sound("flash", GLASS, -4.0)
	_stranger.visible = frame == FRAMES - 1
	_flash.show()
	_flash.light_energy = 1.7
	_bulb.emission_energy_multiplier = 14.0
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await _wait(0.06)
	if DisplayServer.get_name() != "headless":
		PhotoStrip.add(strip, frame, _viewport.get_texture().get_image())
	_stranger.hide()
	if stool.player == null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var fade := create_tween()
	fade.tween_property(_flash, "light_energy", 0.0, 0.22)
	fade.parallel().tween_property(_bulb, "emission_energy_multiplier", 0.25, 0.3)
	fade.tween_callback(_flash.hide)


func _deliver() -> void:
	_slot.enabled = true
	_slot.show()
	for child: Node in _slot.get_children():
		if not child is CollisionShape3D:
			child.queue_free()
	var sheet := PhotoStrip.paper(strip)
	sheet.position = Vector3(0, 0.03, 0)
	_slot.add_child(sheet)
	sound("tile", SLOT, -10.0, 0.8)
	fact("photo_booth")


func _take(player: Player) -> void:
	Hands.of(player).take(PhotoStrip.held(strip))
	_slot.enabled = false
	_slot.hide()
	_pin()


## The booth keeps a copy for the frame on its front.
func _pin() -> void:
	if _pinned != null:
		_pinned.queue_free()
	_pinned = PhotoStrip.paper(strip)
	_pinned.position = Vector3(0.84, 1.05, 0.444)
	add_child(_pinned)


func capture() -> Dictionary:
	if strip == null or _busy:
		return {}
	return {"strip": Marshalls.raw_to_base64(strip.save_jpg_to_buffer(0.85)), "waiting": _slot.enabled}


func restore(state: Dictionary) -> void:
	if not state.has("strip"):
		return
	strip = Image.new()
	if strip.load_jpg_from_buffer(Marshalls.base64_to_raw(state.strip)) != OK:
		strip = null
		return
	strip.convert(Image.FORMAT_L8)
	if state.get("waiting", false):
		_deliver()
	else:
		_pin()
