class_name AirportDetector
extends Prop
## The walk-through metal detector. It says nothing about the player, only about
## what they carry. Every so often it finds something a few steps behind them.
## The camera over it takes the photograph that ends up in the player's suitcase.

const WIDE := 0.92
const FOLLOWED := 3.4 # Seconds behind.

var passes := 0

var _lights: Array[MeshInstance3D] = []
var _side := 0.0
var _eye: SubViewport
var _inside := false


func _ready() -> void:
	add_to_group(&"airport_checkpoint")
	var weld := Office80Weld.new()
	for side: float in [-1.0, 1.0]:
		weld.box(Vector3(0.09, 2.1, 0.55), Vector3(side * (WIDE / 2.0 + 0.045), 1.05, 0), "#c9c5b6 r0.5", Vector3.ZERO, 0.02)
		Blocks.add_shape(self, "Post", Vector3(0.09, 2.2, 0.55), Vector3(side * (WIDE / 2.0 + 0.045), 1.1, 0))
	weld.box(Vector3(WIDE + 0.18, 0.2, 0.55), Vector3(0, 2.2, 0), "#c9c5b6 r0.5", Vector3.ZERO, 0.02)
	weld.box(Vector3(WIDE - 0.1, 0.008, 0.5), Vector3(0, 0.004, 0), AirportKit.RUBBER)
	part(weld.done(), Vector3.ZERO)
	for face: float in [-1.0, 1.0]:
		var label := words("ONE AT A TIME", 0.07, Vector3(-0.12, 2.2, face * 0.278), Color("23272b"), "sign")
		label.rotation.y = 0.0 if face > 0.0 else PI
		label.position.x *= face
		_lights.append(rounded(Vector3(0.12, 0.07, 0.02), 0.01, Vector3(0.36 * face, 2.2, face * 0.278), "#2f8a4c g1.2"))


func _physics_process(_delta: float) -> void:
	var player := AirportKit.player(self)
	if player == null:
		return
	var at := to_local(player.global_position)
	var inside := absf(at.x) < WIDE / 2.0 and absf(at.z) < 0.6 and absf(at.y) < 1.0
	if inside and signf(at.z) != _side and _inside:
		_pass(player)
	_side = signf(at.z)
	_inside = inside


func _pass(player: Player) -> void:
	passes += 1
	var held := Hands.of(player).item
	if held != null and bool(held.data.get("metal", false)):
		_find()
	else:
		sound("airport_scan", Vector3(0, 2.1, 0), -14.0)
	var airport := Airport.of(self)
	if airport != null:
		airport.memory["scanned"] = true
	if passes % 3 == 0:
		await get_tree().create_timer(FOLLOWED, false).timeout
		if is_inside_tree():
			_find()


func _find() -> void:
	sound("airport_metal", Vector3(0, 2.1, 0), -6.0)
	for light: MeshInstance3D in _lights:
		var blink := light.create_tween()
		for i: int in 3:
			blink.tween_callback(light.set_surface_override_material.bind(0, Blocks.material("#c8281e g2")))
			blink.tween_interval(0.22)
			blink.tween_callback(light.set_surface_override_material.bind(0, null))
			blink.tween_interval(0.12)


## The checkpoint as its own camera sees it, or null if nobody has been through.
func photograph() -> Texture2D:
	var airport := Airport.of(self)
	if airport == null or not airport.memory.get("scanned", false):
		return null
	if _eye == null:
		_eye = SubViewport.new()
		_eye.size = Vector2i(320, 213)
		_eye.world_3d = get_world_3d()
		_eye.positional_shadow_atlas_size = 0
		add_child(_eye)
		var camera := Camera3D.new()
		camera.fov = 62.0
		camera.cull_mask = 1
		_eye.add_child(camera)
		camera.global_transform = global_transform * Transform3D(Basis.looking_at(Vector3(0.45, -0.9, 2.6)), Vector3(-0.8, 3.0, -2.9))
	_eye.render_target_update_mode = SubViewport.UPDATE_ONCE
	return _eye.get_texture()
