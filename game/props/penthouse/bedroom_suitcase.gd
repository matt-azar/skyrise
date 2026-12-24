extends PenthouseRoom
## An open suitcase, half unpacked: a photograph lying face down, a token from the
## arcade, a hat, folded clothes. The ticket is a document of its own.

var _photo: Node3D
var _up := false
var _turning: Interactable
var _token: Node3D
var _slot: Interactable


func _ready() -> void:
	remember()
	_photo = pivot(Vector3(0.2, 0.146, 0.05))
	_photo.rotation = Vector3(0, 0.3, PI)
	box(Vector3(0.13, 0.0012, 0.092), Vector3.ZERO, "#e4d9bc r0.8", _photo)
	picture("photo.jpg", Vector2(0.118, 0.08), Vector3(0, 0.0012, 0), _photo).rotation.x = -PI / 2.0
	var back := words("Ivy, on the terrace.\nThursday.", 0.011, Vector3(0, -0.001, 0), Color("33406a"), "hand", _photo)
	back.rotation = Vector3(PI / 2.0, 0, 0)
	_turning = handle("", Vector3(0.16, 0.05, 0.13), Vector3(0.2, 0.16, 0.05), func(_player: Player) -> void:
		_turn(not _up)
		Captions.say(self, "A chair, a hat, the whole city lit. Ivy has just stepped out of the picture." if _up else "On the back: \"Ivy, on the terrace. Thursday.\""))
	_token = pivot(Vector3(-0.25, 0.128, 0.1))
	_token.add_child(_coin())
	_slot = handle("Take the token", Vector3(0.09, 0.05, 0.09), Vector3(-0.25, 0.14, 0.1), _use_token)
	_turn(false, true)


func more() -> Variant:
	return _up


func restore_more(state: Variant) -> void:
	_turn(bool(state), true)


func _turn(now: bool, instant := false) -> void:
	_up = now
	_turning.prompt = "Turn the photograph back" if now else "Turn over the photograph"
	var goal := 0.0 if now else PI
	if instant:
		_photo.rotation.z = goal
		return
	sound("page", _photo.position, -10.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_photo, "position:y", 0.25, 0.2)
	tween.parallel().tween_property(_photo, "rotation:z", goal, 0.42)
	tween.tween_property(_photo, "position:y", 0.146, 0.18)


func _coin() -> Node3D:
	var coin := Node3D.new()
	cylinder(0.015, 0.0025, Vector3(0, 0.0013, 0), "pent_brass", coin)
	cylinder(0.012, 0.003, Vector3(0, 0.0016, 0), "#a87a34 r0.4 m0.9", coin)
	words("12", 0.013, Vector3(0, 0.0034, 0), Color("5a3a12"), "deco", coin).rotation.x = -PI / 2.0
	return coin


func _use_token(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"arcade_token":
		hands.discard()
		_token.show()
		_slot.prompt = "Take the token"
		sound(S + "glass", _token.position, -16.0)
		return
	if not _token.visible:
		return
	_token.hide()
	_slot.prompt = "Put back the token"
	var token := Held.new(&"arcade_token", "Arcade token", Vector3(0.03, 0.004, 0.03))
	token.add_child(_coin())
	token.pose = Transform3D(Basis(Vector3.RIGHT, 0.8), Vector3(0.09, -0.09, -0.24))
	token.verb = "Flip"
	token.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, S + "glass", Vector3(0, -0.1, -0.2), -14.0, 1.3)
		var coin := token.get_child(0) as Node3D
		var toss := coin.create_tween()
		toss.tween_property(coin, "position:y", 0.07, 0.22).set_ease(Tween.EASE_OUT)
		toss.parallel().tween_property(coin, "rotation:x", TAU * 3.0, 0.45).from(0.0)
		toss.tween_property(coin, "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN)
		toss.tween_callback(func() -> void: Captions.say(by, ["Level 12.", "\"Good for one game.\"", "Level 12 again. Both sides say it."].pick_random()))
	hands.take(token)
	sound(S + "piece_up", _token.position, -10.0)
