class_name PierCoasterPhoto
extends Prop
## Takes a picture of the train on the first drop, and shows and prints the last one.

const SIZE := Vector2i(480, 352)
const SCREEN := Vector2(0.56, 0.41)
## The camera on its post beside the drop, and what it looks at, from the ride's origin.
const CAMERA_AT := Vector3(4.35, 6.9, 0.9)
const CAMERA_TO := Vector3(3.45, 7.35, -4.2)

## The last picture, or null.
var picture: ImageTexture
var number := 0

var _screen: StandardMaterial3D
var _count: Label3D
var _view: SubViewport
var _camera: Camera3D
var _flash: OmniLight3D
var _ride: PierCoasterRide


func _ready() -> void:
	remember()
	var glass := QuadMesh.new()
	glass.size = SCREEN
	_screen = StandardMaterial3D.new()
	_screen.albedo_color = Color("191a18")
	_screen.roughness = 0.35
	glass.material = _screen
	part(glass, Vector3(0, 1.4, 0.297))
	words("YOUR PICTURE", 0.085, Vector3(0, 1.825, 0.292), Color("7a3428"), "sign")
	words("on The Nor'easter", 0.05, Vector3(0, 1.75, 0.292), Color("5a4a3a"), "script")
	_count = words("", 0.036, Vector3(0, 1.085, 0.29), Color("e2d2aa"), "typed")
	handle("Take the picture", Vector3(0.74, 1.0, 0.1), Vector3(0, 1.25, 0.32), _print)
	_describe()
	FloorManager.when_complete(_set_up)


func capture() -> Variant:
	if picture == null:
		return {"number": number}
	return {"number": number, "picture": Marshalls.raw_to_base64(picture.get_image().save_jpg_to_buffer(0.8))}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	number = int(saved.get("number", 0))
	if saved.has("picture"):
		var image := Image.new()
		if image.load_jpg_from_buffer(Marshalls.base64_to_raw(String(saved.picture))) == OK:
			_show(image)
	_describe()


func _set_up() -> void:
	_ride = PierCoasterRide.of(self)
	if _ride == null:
		return
	_ride.passed_camera.connect(_take)
	# A box camera on a bracket, bolted to the gallery.
	var post := _ride.pivot(CAMERA_AT)
	post.look_at_from_position(_ride.to_global(CAMERA_AT), _ride.to_global(CAMERA_TO))
	_ride.box(Vector3(0.16, 0.16, 0.24), Vector3(0, 0, 0.16), "pier_car_teal", post)
	_ride.cylinder(0.045, 0.06, Vector3(0, 0, 0.03), "#2a2622 r0.4 m0.5", post).rotation.x = PI / 2.0
	_ride.cylinder(0.09, 0.03, Vector3(0, 0.17, 0.1), "#b9b3a4 r0.3 m0.6", post).rotation.x = PI / 2.0
	_ride.box(Vector3(0.04, 0.04, 0.5), Vector3(0.1, -0.08, 0.4), "pier_car_iron", post)
	_flash = _ride.lamp(CAMERA_AT + Vector3(0, 0.17, -0.1), Color("eef2ff"), 0.0, 9.0)
	_flash.visible = false
	_view = SubViewport.new()
	SecondView.like_the_screen(_view)
	_view.size = SIZE
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_camera = Camera3D.new()
	_camera.fov = 31.0
	_view.add_child(_camera)
	_camera.global_transform = post.global_transform


func _take() -> void:
	number += 1
	_ride.sound("pier_coaster_flash", CAMERA_AT, -2.0)
	_flash.visible = true
	_flash.light_energy = 5.0
	create_tween().tween_property(_flash, ^"light_energy", 0.0, 0.35)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i: int in 3: # Until it has been drawn.
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless": # There is nothing to read when running without a screen.
		_show(_view.get_texture().get_image())
	_describe()
	get_tree().create_timer(0.5).timeout.connect(func() -> void: _flash.visible = false)


func _show(image: Image) -> void:
	image.clear_mipmaps()
	if image.get_format() != Image.FORMAT_RGB8:
		image.convert(Image.FORMAT_RGB8)
	picture = ImageTexture.create_from_image(image)
	_screen.albedo_color = Color(1.0, 0.92, 0.78) # Old paper
	_screen.albedo_texture = picture
	_screen.emission_enabled = true
	_screen.emission_texture = picture
	_screen.emission_energy_multiplier = 0.35


func _describe() -> void:
	_count.text = "TRIP %d" % (2213 + number) if number > 0 else "RIDE FIRST"


func _print(player: Player) -> void:
	if number == 0:
		Captions.say(self, "There is no picture yet. It takes one each trip.", 3.0)
		return
	sound("pier_coaster_print", Vector3(0, 0.8, 0.3))
	var held := Held.new(&"coaster_picture", "Coaster picture", Vector3(0.18, 0.01, 0.14))
	held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(68), 0, 0)), Vector3(0.14, -0.13, -0.4))
	box(Vector3(0.2, 0.002, 0.165), Vector3.ZERO, "#dfd5bd r0.6", held)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.18, 0.132)
	sheet.material = _screen.duplicate()
	var print_ := part(sheet, Vector3(0, 0.002, -0.009), held)
	print_.rotation.x = -PI / 2.0
	var label := words("The Nor'easter    trip %d" % (2213 + number), 0.011, Vector3(0, 0.002, 0.07), Color("3b3a52"), "hand", held)
	label.rotation.x = -PI / 2.0
	held.verb = "Look"
	held.on_use = func(by: Player) -> void: Captions.say(by, "It shows the train on the first drop.", 3.0)
	Hands.of(player).take(held)
