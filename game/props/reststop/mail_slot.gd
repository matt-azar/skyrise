extends Prop
## The pigeonhole for room 201 in the office. A posted card turns up here once
## the player has been away from the desk.

const AWAY := 12.0

var _paper: RestStopPaper
var _picture: MeshInstance3D


func _ready() -> void:
	RestStop.of(self).changed.connect(func(key: StringName) -> void:
		if key == &"mail":
			_show())
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_maybe_arrive)
	add_child(clock)
	_show()


func _maybe_arrive() -> void:
	var stop := RestStop.of(self)
	var camera := get_viewport().get_camera_3d()
	if stop.value(&"posted") == null or camera == null or camera.global_position.distance_to(global_position) < AWAY:
		return
	stop.put(&"mail", stop.value(&"posted"))
	stop.put(&"posted", null)


func _show() -> void:
	if _paper != null:
		_paper.queue_free()
		_picture.queue_free()
		_paper = null
	var mail: Variant = RestStop.of(self).value(&"mail")
	if mail == null:
		return
	_paper = RestStopPaper.new()
	_paper.made = preload("res://game/props/reststop/writing_ledge.gd").back(String(mail.words), "RETURN TO SENDER\nADDRESS NOT FAR ENOUGH")
	_paper.made["size"] = [0.15, 0.106]
	_paper.lying = false
	_paper.position = Vector3(0, 0.07, 0.02)
	_paper.rotation.x = -0.15
	add_child(_paper)
	_paper.prompt = "Read the mail for 201"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.15, 0.1)
	quad.material = RestStopPostcards.picture_of(int(mail.design))
	_picture = part(quad, Vector3(0.012, 0.075, 0.012))
	_picture.rotation = Vector3(-0.15, 0, -0.06)
