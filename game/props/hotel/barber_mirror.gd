class_name HotelBarberMirror
extends Prop
## The barber's long mirror. It is a real one: a second camera draws the room
## from behind the glass while somebody is near. Steam fogs it, a hand wipes it,
## and what is written in the fog was not written by the player.
##
## The origin is on the floor at the wall, and the glass faces +Z.

const GROUP := &"hotel_barber_mirror"
const SIZE := Vector2(5.7, 1.36)
const MIDDLE := Vector3(0, 1.84, 0.035)
const MASK := Vector2i(456, 109)
const FADE_SECONDS := 150.0
## Letters as strokes in a box one wide and one tall, y down.
const WORD: Array[Array] = [
	[[0, 1], [0, 0], [0.7, 1], [0.7, 0]],
	[[0.7, 0], [0, 0], [0, 0.5], [0.55, 0.5], [0, 0.5], [0, 1], [0.7, 1]],
	[[0, 0], [0.7, 1]], [[0.7, 0], [0, 1]],
	[[0, 0], [0.8, 0]], [[0.4, 0], [0.4, 1]],
]
const PLACES: Array[float] = [0.0, 1.0, 2.0, 2.0, 3.0, 3.0]

var fog := 0.0
var has_word := false

var _view: SubViewport
var _camera: Camera3D
var _glass: MeshInstance3D
var _look: ShaderMaterial
var _wiped: Image
var _texture: ImageTexture
var _handle: Interactable
var _steam := 0.0
var _said := false
var _near: VisibleOnScreenNotifier3D


func _ready() -> void:
	add_to_group(GROUP)
	_view = SubViewport.new()
	_view.size = Vector2i(1368, 326)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_camera = Camera3D.new()
	_view.add_child(_camera)
	_wiped = Image.create_empty(MASK.x, MASK.y, false, Image.FORMAT_L8)
	_texture = ImageTexture.create_from_image(_wiped)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/hotel/barber_mirror.gdshader") as Shader
	_look.set_shader_parameter(&"view", _view.get_texture())
	_look.set_shader_parameter(&"wiped", _texture)
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = _look
	_glass = part(quad, MIDDLE)
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_near = VisibleOnScreenNotifier3D.new()
	_near.aabb = AABB(MIDDLE - Vector3(SIZE.x, SIZE.y, 0.1) / 2.0, Vector3(SIZE.x, SIZE.y, 0.1))
	add_child(_near)
	_near.screen_entered.connect(set_process.bind(true))
	_handle = handle("Wipe the mirror", Vector3(SIZE.x, SIZE.y, 0.04), MIDDLE, _on_wiped)
	_handle.enabled = false
	_handle.collision_layer = 0


## Something hot is running. `amount` is how much steam, 1 being all of it.
func steam(amount: float) -> void:
	_steam = minf(_steam + amount, 1.0)
	set_process(true)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var eye := to_local(camera.global_position) if camera != null else Vector3(0, 0, 99)
	var is_seen := _near.is_on_screen() and eye.z > 0.12 and eye.z < 6.4 and absf(eye.x) < 7.0 and eye.y > 0.0 and eye.y < 3.6
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_seen else SubViewport.UPDATE_DISABLED
	if is_seen:
		_place_camera(eye)
	if _steam > 0.0:
		var more := minf(_steam, delta * 0.22)
		_steam -= more
		fog = minf(fog + more, 1.0)
	else:
		fog = maxf(fog - delta / FADE_SECONDS, 0.0)
	_look.set_shader_parameter(&"fog", fog)
	var can_wipe := fog > 0.2
	if can_wipe != _handle.enabled:
		_handle.enabled = can_wipe
		_handle.collision_layer = Interactable.LAYER if can_wipe else 0
	if fog == 0.0 and (has_word or _said):
		has_word = false
		_said = false
		_wiped.fill(Color.BLACK)
		_texture.update(_wiped)
	if fog > 0.75 and not has_word:
		var hotel := Hotel.of(self)
		if hotel != null and not hotel.is_watched(to_global(MIDDLE + Vector3(-2.0, 0, 0))):
			_write()
	if not is_seen and fog == 0.0:
		set_process(false)


## Looks out of the wall through the glass, from where the eye's reflection is.
func _place_camera(eye: Vector3) -> void:
	var away := eye.z - MIDDLE.z
	_camera.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(eye.x, eye.y, MIDDLE.z - away))
	_camera.set_frustum(SIZE.y, Vector2(eye.x - MIDDLE.x, MIDDLE.y - eye.y), maxf(away, 0.05), away + 11.0)


func _write() -> void:
	has_word = true
	var corner := Vector2(0.055, 0.3)
	for i: int in WORD.size():
		var stroke := WORD[i]
		for j: int in stroke.size() - 1:
			var from := Vector2(stroke[j][0], stroke[j][1])
			var to := Vector2(stroke[j + 1][0], stroke[j + 1][1])
			for step: int in 25:
				var at := from.lerp(to, step / 24.0)
				at.y += sin(at.x * 3.0 + PLACES[i]) * 0.03
				_dab(corner + Vector2((at.x + PLACES[i] * 1.08) * 0.052, at.y * 0.36), 2.4, 0.85)
	_texture.update(_wiped)
	Facts.put("hotel.mirror_word")


func _on_wiped(player: Player) -> void:
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	var hit := from + way * ((MIDDLE.z - from.z) / minf(way.z, -0.01)) - MIDDLE
	wipe(Vector2(hit.x / SIZE.x + 0.5, 0.5 - hit.y / SIZE.y))


## Clears an arc of fog around a point, given from 0 to 1 across and down.
func wipe(at: Vector2) -> void:
	for step: int in 22:
		var angle := PI * (1.12 + 0.76 * step / 21.0)
		_dab(at + Vector2(cos(angle) * 0.07, (sin(angle) + 0.7) * 0.2), 14.0, 0.5)
	_texture.update(_wiped)
	sound("hotel_lib_squeak", MIDDLE + Vector3((at.x - 0.5) * SIZE.x, 0, 0.05), -8.0, randf_range(0.85, 1.1))
	if not _said:
		_said = true
		Captions.say(self, "You wipe the glass. The room is in it, and the chairs. You are not.")


func _dab(at: Vector2, radius: float, strength: float) -> void:
	var center := at * Vector2(MASK)
	for x: int in range(maxi(int(center.x - radius), 0), mini(int(center.x + radius) + 2, MASK.x)):
		for y: int in range(maxi(int(center.y - radius), 0), mini(int(center.y + radius) + 2, MASK.y)):
			var near := 1.0 - Vector2(x, y).distance_to(center) / radius
			if near > 0.0:
				var old := _wiped.get_pixel(x, y).r
				_wiped.set_pixel(x, y, Color(minf(old + minf(near * 2.0, 1.0) * strength, 1.0), 0, 0))
