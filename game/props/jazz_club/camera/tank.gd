class_name LullCameraTank
extends Prop
## The tank that turns exposed plates into negatives, and the rack they drain in. It stands on
## the darkroom's counter, facing +Z.

var _handle: Interactable
var _rack: Node3D
var _lid: Node3D
var _hand: Node3D
var _tick := 0.0
var _album: LullCameraAlbum


func _ready() -> void:
	var tank := pivot(Vector3(-0.17, 0, 0))
	rounded(Vector3(0.2, 0.2, 0.16), 0.012, Vector3(0, 0.1, 0), "#1b1a1d r0.3", tank)
	words("KEEP SHUT", 0.018, Vector3(0, 0.12, 0.0815), Color("#e6dabd"), "typed", tank)
	LullCameraKit.merge(tank)
	_lid = pivot(Vector3(-0.17, 0.2, 0))
	rounded(Vector3(0.21, 0.018, 0.17), 0.005, Vector3(0, 0.009, 0), "#1b1a1d r0.3", _lid)
	rounded(Vector3(0.03, 0.02, 0.03), 0.006, Vector3(0, 0.028, 0), "#c9c8c4 r0.25 m1", _lid)
	# A little clockwork timer beside it.
	var clock := pivot(Vector3(0.0, 0.05, 0.03))
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.03), Vector2(0.04, 0.034), Vector2(0, 0.034)], Vector3(0, 0, -0.03), "#e6dabd r0.5", clock).rotation.x = PI / 2.0
	for i: int in 12:
		var a := TAU * i / 12.0
		box(Vector3(0.002, 0.007, 0.001), Vector3(sin(a) * 0.033, cos(a) * 0.033, 0.0045), "#1b1613 r0.8", clock).rotation.z = -a
	_hand = pivot(Vector3(0, 0, 0.0055), clock)
	box(Vector3(0.0025, 0.028, 0.001), Vector3(0, 0.011, 0), "#a03028 r0.5", _hand)
	var stand := pivot(Vector3(0.2, 0, 0))
	for z: float in [-1.0, 1.0]:
		box(Vector3(0.24, 0.014, 0.012), Vector3(0, 0.012, z * 0.05), "#8a5a34 r0.5", stand)
	for i: int in 12:
		for z: float in [-1.0, 1.0]:
			cylinder(0.0025, 0.06, Vector3(-0.11 + i * 0.02, 0.045, z * 0.05), "#8a5a34 r0.5", stand)
	LullCameraKit.merge(stand)
	_rack = pivot(Vector3(0.2, 0.02, 0))
	_handle = handle("Look in the tank", Vector3(0.6, 0.34, 0.24), Vector3(0.02, 0.16, 0), _use)
	FloorManager.when_complete(func() -> void:
		if is_inside_tree():
			_album = LullCameraAlbum.of(self)
			if _album != null:
				_album.changed.connect(_show)
				_show())


func _use(by: Player) -> void:
	if _album == null:
		return
	if not _album.bathing.is_empty():
		Captions.say(self, "Still in the bath. A few more seconds.")
		return
	if _album.plates.is_empty():
		Captions.say(self, "%d on the rack, ready to print." % _album.negatives.size() if not _album.negatives.is_empty() else "No plates to develop. The press camera is in the studio.")
		return
	var lights := LullCameraLights.of(self)
	var is_dark := lights == null or lights.is_dark()
	var count := _album.bathe(is_dark)
	fact("jazz_camera_tank")
	sound("hotel_slosh", Vector3(-0.17, 0.2, 0), -8.0)
	var tween := create_tween()
	tween.tween_property(_lid, ^"position:y", 0.34, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lid, ^"position:y", 0.2, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: sound("jazz_camera_set", Vector3(-0.17, 0.2, 0), -16.0, 1.5))
	if not is_dark:
		Captions.say(self, "In white light. %s." % ("That plate now shows a light bulb" if count == 1 else "Those %d plates now show a light bulb" % count))
	else:
		Captions.say(self, "%s in the tank. There are fresh ones in the bag." % ("One plate" if count == 1 else "%d plates" % count))
	Hands.of(by).describe()


func _process(delta: float) -> void:
	if _album == null:
		return
	if _album.bathing.is_empty():
		_handle.prompt = "Put the plates in the tank" if not _album.plates.is_empty() else "Look at the negatives"
		return
	_handle.prompt = "Wait for the tank"
	_hand.rotation.z = TAU * _album.bath / 60.0 * 2.0
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		sound("museum_tick", Vector3(0, 0.05, 0), -16.0)


func _show() -> void:
	for old: Node in _rack.get_children():
		old.queue_free()
	for i: int in _album.negatives.size():
		var look := LullCameraPhoto.paper()
		LullCameraPhoto.put_on(look, _album, _album.negatives[i])
		look.set_shader_parameter(&"negative", 1.0)
		look.set_shader_parameter(&"border", Vector2(0.02, 0.025))
		var glass := QuadMesh.new()
		glass.size = Vector2(0.1, 0.08)
		glass.material = look
		var node := part(glass, Vector3(-0.1 + i * 0.02, 0.048, 0), _rack)
		node.rotation = Vector3(-0.12, -0.9, 0)
		part(Blocks.box_mesh(Vector3(0.1, 0.08, 0.0012), "#2a2c30 r0.1"), Vector3(-0.1 + i * 0.02, 0.048, 0) - node.basis.z * 0.001, _rack).rotation = node.rotation
	if _album.bathing.is_empty() and _hand != null:
		_hand.rotation.z = 0.0
