class_name HotelVanceCamera
extends HotelStory
## Miss Vance's camera. Carry it and take pictures, then develop them in her
## bathroom.

const EXPOSURES := 6

var _here: Node3D
var _handle: Interactable
var _out: Held
var _busy := false


func _ready() -> void:
	_here = pivot(Vector3.ZERO)
	_make_camera(_here)
	_handle = handle("Borrow the camera", Vector3(0.24, 0.2, 0.2), Vector3(0, 0.08, 0), _take)
	begin_story()


## Its body, with the lens toward -Z like a camera held up.
func _make_camera(home: Node3D) -> void:
	rounded(Vector3(0.15, 0.085, 0.05), 0.012, Vector3(0, 0.05, 0), "leather", home)
	rounded(Vector3(0.152, 0.014, 0.052), 0.005, Vector3(0, 0.098, 0), "chrome", home)
	rounded(Vector3(0.05, 0.022, 0.034), 0.006, Vector3(0, 0.114, 0), "chrome", home)
	for i: int in 3: # The lens in its bellows.
		cylinder(0.034 - i * 0.004, 0.02, Vector3(0, 0.05, -0.032 - i * 0.017), "marble_black" if i < 2 else "chrome", home).rotation.x = PI / 2.0
	cylinder(0.02, 0.003, Vector3(0, 0.05, -0.0765), "#20304a r0.05 m0.6", home).rotation.x = PI / 2.0
	cylinder(0.008, 0.012, Vector3(0.05, 0.11, 0), "hotel_brass", home)
	cylinder(0.012, 0.01, Vector3(-0.055, 0.11, 0), "hotel_brass", home)
	tube([Vector3(-0.075, 0.09, 0), Vector3(-0.1, 0.03, 0.04), Vector3(-0.06, 0.006, 0.09), Vector3(0.05, 0.005, 0.1), Vector3(0.1, 0.03, 0.04), Vector3(0.075, 0.09, 0)] as Array[Vector3], 0.004, "leather", home)


func _take(by: Player) -> void:
	if _out != null and is_instance_valid(_out):
		if Hands.of(by).item == _out: # Put it back where it was.
			Hands.of(by).discard()
			_set_out(null)
		return
	var held := Held.new(&"vance_camera", "Camera", Vector3(0.15, 0.12, 0.12))
	_make_camera(held)
	held.verb = "Take a picture"
	held.pose = Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.13, -0.2, -0.36))
	held.on_use = _shoot
	_set_out(held)
	held.tree_exited.connect(_check_home, CONNECT_DEFERRED)
	Hands.of(by).take(held)
	Captions.say(self, "There are six pictures on the roll. The darkroom is in the bathroom.")


func _set_out(held: Held) -> void:
	_out = held
	_here.visible = held == null
	_handle.prompt = "Borrow the camera" if held == null else "Put the camera back"


## If the camera is gone for good, it is back on the shelf next time.
func _check_home() -> void:
	if is_inside_tree() and (not is_instance_valid(_out) or _out.is_queued_for_deletion()):
		_set_out(null)


func _shoot(by: Player) -> void:
	var room := get_tree().get_first_node_in_group(HotelDarkroom.GROUP) as HotelDarkroom
	if _busy or room == null:
		return
	if room.film().size() >= EXPOSURES:
		Sounds.play(by, "click", Vector3(0, 1.5, 0), -14.0)
		Captions.say(self, "The roll is finished. Develop it in room 2403.")
		return
	_busy = true
	var held := _out
	var rest := held.pose
	var eye := by.camera.global_transform
	held.hide()
	var shot := await room.take_picture(eye)
	if not is_instance_valid(held):
		_busy = false
		return
	held.show()
	Sounds.play(by, "hotel_shutter", Vector3(0, 1.5, 0), -6.0)
	var hotel := Hotel.of(self)
	room.add_negative(shot, room._place_name(hotel.player_place()) if hotel != null else "")
	held.pose.origin += Vector3(-0.1, 0.1, 0.06)
	await pause(0.18)
	if is_instance_valid(held):
		held.pose = rest
	_busy = false
	var left := EXPOSURES - room.film().size()
	Captions.say(self, "%d left on the roll." % left if left != 1 else "One left on the roll.")
