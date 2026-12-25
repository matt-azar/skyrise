class_name LullCameraPress
extends Prop
## Birdie Kane's press camera, on its shelf. Carry it anywhere in the club. F brings
## the finder to the eye, and Space takes the picture.

const ID := &"lull_press_camera"
const FIELD := 51.0 ## Degrees from the top of a picture to its bottom.

var _here: Node3D
var _handle: Interactable
var _out: Held
var _bulb: Node3D
var _exposure: LullCameraExposure
var _finder: LullCameraFinder
var _busy := false
var _holder: Player


func _ready() -> void:
	_here = pivot(Vector3.ZERO)
	_here.rotation.y = PI - 0.35
	LullCameraKit.press_camera(_here)
	_handle = handle("Pick up the press camera", Vector3(0.36, 0.34, 0.3), Vector3(0, 0.17, 0), _take)
	_exposure = LullCameraExposure.new()
	add_child(_exposure)
	FloorManager.when_complete(func() -> void:
		if is_inside_tree():
			_exposure.crowd.look_around(self))
	set_process(false)
	set_process_input(false)


func is_raised() -> bool:
	return _finder != null


func _take(by: Player) -> void:
	if _out != null and is_instance_valid(_out):
		if Hands.of(by).item == _out:
			Hands.of(by).discard()
			_set_out(null)
			sound("jazz_camera_set", Vector3.ZERO, -8.0)
		return
	var held := Held.new(ID, "Press camera", Vector3(0.3, 0.26, 0.2))
	_bulb = LullCameraKit.press_camera(held)
	held.verb = "Raise it"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.16, 0.05)), Vector3(0.17, -0.36, -0.46))
	held.on_use = _raise
	held.mass = 1.6
	_set_out(held)
	held.tree_exiting.connect(lower)
	held.tree_exited.connect(_check_home, CONNECT_DEFERRED)
	Hands.of(by).take(held)
	sound("jazz_camera_set", Vector3.ZERO, -10.0, 1.2)
	var album := LullCameraAlbum.of(self)
	if album != null:
		Captions.say(self, "There are six plates in the bag." if album.plates.is_empty() else _plates_left(album))


func _set_out(held: Held) -> void:
	_out = held
	_here.visible = held == null
	_handle.prompt = "Pick up the press camera" if held == null else "Put the camera back"


## If the camera is gone for good, it is back on the shelf next time.
func _check_home() -> void:
	if is_inside_tree() and (not is_instance_valid(_out) or _out.is_queued_for_deletion()):
		_set_out(null)


func _raise(by: Player) -> void:
	if is_raised():
		lower()
		return
	var album := LullCameraAlbum.of(self)
	if album == null or _busy:
		return
	_holder = by
	_finder = LullCameraFinder.new()
	_finder.frame = tan(deg_to_rad(FIELD / 2.0)) / tan(deg_to_rad(Settings.field_of_view / 2.0))
	_finder.hint = "[Space] Take it"
	_finder.plates = album.left_in_bag()
	add_child(_finder)
	_out.scale = Vector3.ONE * 0.001 # Its own finder is what the player sees now.
	_out.verb = "Lower it"
	Hands.of(by).describe()
	sound_at(by, "jazz_camera_raise", -14.0)
	set_process(true)
	set_process_input(true)


func lower() -> void:
	if not is_raised():
		return
	_finder.queue_free()
	_finder = null
	set_process(false)
	set_process_input(false)
	if is_instance_valid(_out):
		_out.scale = Vector3.ONE
		_out.transform = _out.pose
		_out.verb = "Raise it"
		if _out.get_parent() is Hands and is_instance_valid(_holder) and _holder.is_inside_tree():
			Hands.of(_holder).describe()


func _process(delta: float) -> void:
	if not is_instance_valid(_holder) or _holder.station != null or _holder.frozen:
		lower()
		return
	var turned := Vector2(_out.position.x - _out.pose.origin.x, _out.pose.origin.y - _out.position.y) * 260.0
	_finder.sway(_finder._sway.lerp(turned, 1.0 - exp(-12.0 * delta)))


## Space and the left button are the shutter while the camera is up, whatever is in reach.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		shoot()


func shoot() -> void:
	var album := LullCameraAlbum.of(self)
	if _busy or album == null or not is_raised():
		return
	if album.left_in_bag() <= 0:
		sound_at(_holder, "click", -10.0)
		Captions.say(self, "There are no plates left. Develop them in the darkroom.")
		return
	_busy = true
	var by := _holder
	var club := Lull.of(self)
	var eye := by.camera.global_transform
	_exposure.crowd.look_around(self)
	var wide := 2.0 * atan(tan(deg_to_rad(FIELD / 2.0)) * LullCameraExposure.SHAPE)
	var coming := LullCameraCrowd.COMING[album.peopled % LullCameraCrowd.COMING.size()]
	var places := _exposure.crowd.in_view(eye, deg_to_rad(FIELD), wide)
	if not places.is_empty():
		album.peopled += 1
	sound_at(by, "jazz_camera_pop", 0.0)
	var hands := Hands.of(by)
	hands.hide()
	var picture := await _exposure.take(eye, FIELD, places.slice(0, coming))
	if not is_inside_tree() or not is_instance_valid(by):
		_busy = false
		return
	hands.show()
	album.add_plate(picture, _place_name(club.player_place() if club != null else ""))
	Lull.mark(self, "picture")
	fact("jazz_camera")
	if is_raised():
		_finder.show_plates(album.left_in_bag())
	if is_instance_valid(_bulb): # Spent. The next one goes in while the holder is turned over.
		_bulb.hide()
	await get_tree().create_timer(0.7, false).timeout
	if is_inside_tree() and is_instance_valid(by):
		sound_at(by, "jazz_camera_slide", -8.0)
	await get_tree().create_timer(0.9, false).timeout
	if not is_inside_tree():
		return
	if is_instance_valid(_bulb):
		_bulb.show()
	if album.taken == 1:
		Captions.say(self, "Develop the plate in the darkroom, under the red light.")
	elif album.left_in_bag() <= 1:
		Captions.say(self, _plates_left(album))
	_busy = false


func sound_at(by: Node3D, id: String, volume_db: float) -> void:
	Sounds.play(by, id, Vector3(0, 1.5, 0), volume_db)


func _plates_left(album: LullCameraAlbum) -> String:
	match album.left_in_bag():
		0:
			return "That was the last plate. Develop them in the darkroom."
		1:
			return "There is one plate left."
	return "There are %d plates left." % album.left_in_bag()


static func _place_name(room: String) -> String:
	return {"front_shop": "The shop", "front_stock": "Stock room", "front_foyer": "Foyer", "hall": "The hall", "kitchen": "Kitchen", "gallery": "Gallery", "gallery_ladies": "Ladies'", "gallery_gents": "Gents'",
			"camera_studio": "Studio", "camera_darkroom": "Darkroom", "cellar": "Cellar", "alley": "Alley", "back_corridor": "Backstage", "desk_room": "Arranger's room", "office_room": "Office", "back_band_room": "Band room",
			"booth": "Recording booth", "back_dressing": "Dressing room"}.get(room, "The Lull")
