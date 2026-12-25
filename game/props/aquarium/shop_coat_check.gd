extends Prop
## A coat rail with one coat on it, still wet, and the last cloakroom token.

const NUMBER := 19

var _token_gone := false
var _pocket_empty := false
var _token: Node3D
var _hook: Interactable
var _coat: Node3D
var _coat_handle: Interactable
var _drop: MeshInstance3D
var _next_drop := 2.0


func _ready() -> void:
	remember()
	_coat = pivot(Vector3(0.18, 1.62, 0))
	_coat.rotation.y = 0.5
	part(Sculpted.mesh("hung_coats", "oilskin"), Vector3(0, 0.02, 0), _coat)
	var puddle := part(Shapes.lathe(PackedVector2Array([Vector2(0.21, 0), Vector2(0.2, 0.003), Vector2(0, 0.004)]), Blocks.material("#0b1513 r0.03"), 24, Vector2(1.0, 0.72)), Vector3(0.2, 0.143, 0.0))
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drop = ball(0.006, Vector3(0.2, 0.5, 0), "#cfe4e0 r0.05")
	_drop.hide()
	_coat_handle = handle("Feel the coat", Vector3(0.5, 1.1, 0.4), Vector3(0.0, -0.55, 0), _feel, _coat)
	_token = pivot(Vector3(1.27, 1.44 - 0.24, 0.0))
	_token.add_child(make_token())
	_hook = handle("Take the token", Vector3(0.32, 0.4, 0.1), Vector3(1.36, 1.32, 0), _on_token)


static func make_token() -> Node3D:
	var root := Node3D.new()
	var mesh := ShopMesh.new()
	mesh.turned([Vector2(0.0, -0.0015), Vector2(0.026, -0.0015), Vector2(0.028, 0), Vector2(0.026, 0.0015), Vector2(0, 0.0015)], Vector3(0, -0.026, 0), Color("c8924a"), 28, Vector3(PI / 2.0, 0, 0))
	mesh.rod([Vector3(0, -0.002, 0), Vector3(0.005, 0.004, 0), Vector3(0, 0.01, 0), Vector3(-0.005, 0.004, 0), Vector3(0, -0.002, 0)], 0.0012, Color("c8924a"), 5)
	var node := MeshInstance3D.new()
	node.mesh = mesh.commit(ShopMesh.finish(0.28, 1.0))
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
	var label := Label3D.new()
	label.text = str(NUMBER)
	label.font = Lettering.font("bold")
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = 0.026 / 64.0
	label.modulate = Color("3a2410")
	label.position = Vector3(0, -0.026, 0.0022)
	root.add_child(label)
	return root


func _on_token(player: Player) -> void:
	if _token_gone:
		if Hands.has(self, "cloakroom_token"):
			Hands.of(player).discard()
			sound("aquarium_token", _hook.position, -10.0)
			_set_token(false)
		else:
			Captions.say(self, "There are no tokens left.")
		return
	_set_token(true)
	sound("aquarium_token", _hook.position, -10.0)
	var held := Held.new(&"cloakroom_token", "Token %d" % NUMBER, Vector3(0.06, 0.06, 0.01))
	var token := make_token()
	token.position.y = 0.054
	held.add_child(token)
	held.pose = Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0.09, -0.12, -0.24))
	Hands.of(player).take(held)


func _set_token(gone: bool) -> void:
	_token_gone = gone
	_token.visible = not gone


func _feel(player: Player) -> void:
	sound("aquarium_drip", Vector3(0.2, 0.4, 0), -8.0, 0.9)
	var sway := create_tween()
	sway.tween_property(_coat, "rotation:z", 0.05, 0.25).set_trans(Tween.TRANS_SINE)
	sway.tween_property(_coat, "rotation:z", 0.0, 0.7).set_trans(Tween.TRANS_BOUNCE)
	if Hands.has(self, "cloakroom_token"):
		Captions.say(self, "Token %d. It matches the coat." % NUMBER)
	elif not _pocket_empty:
		_pocket_empty = true
		Captions.say(self, "The coat is wet. There is a ticket in the pocket.")
		Hands.of(player).take(ShopTicket.new(4112, true))
	else:
		Captions.say(self, "The coat is wet.")


func _process(delta: float) -> void:
	_hook.prompt = "Take the token" if not _token_gone else ("Hang up the token" if Hands.has(self, "cloakroom_token") else "Look at the hooks")
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > 64.0:
		return
	_coat_handle.prompt = "Match the token" if Hands.has(self, "cloakroom_token") else "Feel the coat"
	_next_drop -= delta
	if _next_drop > 0.0:
		return
	_next_drop = randf_range(2.5, 5.5)
	_drop.position = Vector3(0.2 + randf_range(-0.12, 0.12), 0.49, randf_range(-0.05, 0.05))
	_drop.show()
	var fall := create_tween()
	fall.tween_property(_drop, "position:y", 0.147, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		_drop.hide()
		sound("aquarium_drip", _drop.position, -20.0, randf_range(0.9, 1.15)))


func capture() -> Variant:
	return {"token": _token_gone, "pocket": _pocket_empty}


func restore(state: Variant) -> void:
	# Whatever was in the hand is hung up again while the player is away.
	_set_token(false)
	_pocket_empty = bool((state as Dictionary).get("pocket", false))
