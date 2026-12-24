class_name MobyInnYojo
extends Prop
## Queequeg's little god Yojo, "like a tenpin, between the andirons". The papered board
## comes off the empty fireplace, and shavings make him a burnt offering, politely.

const PLACE := Vector3(0, 0.045, 0.16)
const BISCUIT := Vector3(0, 0.03, 0.29)

var is_open := false
var offered := 0
var has_biscuit := true

var _board: Node3D
var _board_handle: Interactable
var _yojo: Interactable
var _biscuit: MeshInstance3D
var _ash: MeshInstance3D
var _blaze: Node3D
var _glow: OmniLight3D
var _burning := false
var _check := 0.0


func _ready() -> void:
	remember()
	add_to_group(MobyInnParts.NIGHT)
	_board = pivot(Vector3.ZERO)
	box(Vector3(0.94, 0.80, 0.018), Vector3(0, 0.40, 0), "moby_beam_loose", _board)
	MobyInnParts.panel(self, Vector2(0.90, 0.76), Vector3(0, 0.40, 0.0102), MobyInnParts.picture("fireboard", 0.95), _board)
	_board_handle = handle("", Vector3(0.94, 0.80, 0.06), Vector3(0, 0.40, 0.0), func(_player: Player) -> void:
		_move(not is_open)
		sound("moby_inn_scrape", Vector3(0, 0.3, 0.3), -8.0)
		if is_open and offered == 0:
			Captions.say(self, "“This fire-place made a very appropriate little shrine or chapel.” Somebody has left him his supper."), _board)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.17, 0.27, 0.27), Vector3(side * 0.17, 0.05, 0.27), Vector3(side * 0.17, 0.06, 0.05)], 0.010, MobyInnParts.IRON)
		ball(0.021, Vector3(side * 0.17, 0.285, 0.27), MobyInnParts.BRASS)
		tube([Vector3(side * 0.17 - 0.05, 0.0, 0.28), Vector3(side * 0.17, 0.05, 0.27), Vector3(side * 0.17 + 0.05, 0.0, 0.28)], 0.008, MobyInnParts.IRON)
	box(Vector3(0.20, 0.045, 0.16), Vector3(0, 0.0225, PLACE.z), BRICK)
	MobyInnParts.add(self, "yojo", PLACE, null, "#ffffff", 0.3).scale = Vector3.ONE * 1.1
	_biscuit = lathe([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.045, 0.006), Vector2(0.042, 0.013), Vector2(0, 0.013)], BISCUIT, "#c9a870 r0.95")
	_ash = lathe([Vector2(0, 0), Vector2(0.10, 0), Vector2(0.07, 0.008), Vector2(0, 0.014)], Vector3(0, 0.0, 0.29), "#3b3632 r1")
	_blaze = pivot(Vector3(0, 0.01, 0.29))
	for look: ShaderMaterial in HotelFlames.lay(_blaze, Vector3.ZERO, Vector2(0.34, 0.42)):
		look.set_shader_parameter(&"strength", 1.5)
		look.set_shader_parameter(&"tongues", 3.0)
	_blaze.rotation.x = -0.3 # Toward whoever kneels there.
	_blaze.hide()
	_glow = lamp(Vector3(0, 0.3, 0.55), Color(1.0, 0.55, 0.24), 0.0, 2.6)
	_glow.hide()
	_yojo = handle("Look at the little figure", Vector3(0.30, 0.34, 0.24), Vector3(0, 0.18, 0.22), _on_yojo)
	# "A parcel of outlandish bone fish hooks on the shelf over the fire-place"
	for i: int in 6:
		var x := -0.42 + i * 0.085
		var tall := 0.035 + 0.01 * (i % 3)
		tube([Vector3(x, 1.226, 0.24), Vector3(x + 0.008, 1.226, 0.24 + tall), Vector3(x + 0.03, 1.226, 0.25 + tall), Vector3(x + 0.036, 1.226, 0.265)], 0.0038, MobyInnParts.BONE)
	handle("Look at the fish hooks", Vector3(0.6, 0.08, 0.2), Vector3(-0.2, 1.25, 0.26), func(_player: Player) -> void:
		Captions.say(self, "“Outlandish bone fish hooks.” Each is carved a little differently, for a different fish. He could tell you which."))
	_move(false, true)
	set_process(false)


const BRICK := "#5b3a2e r0.95"


func capture() -> Variant:
	return {"open": is_open, "offered": offered, "biscuit": has_biscuit}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	offered = int(saved.get("offered", 0))
	has_biscuit = bool(saved.get("biscuit", true))
	_move(bool(saved.get("open", false)), true)


func in_the_night() -> void:
	has_biscuit = offered == 0 or not has_biscuit
	_show()


func _move(now: bool, instant := false) -> void:
	is_open = now
	_board_handle.prompt = "Put the board back" if now else "Take away the painted board"
	var to := Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, 0.0, 0.335))
	if now:
		to = Transform3D(Basis(Vector3.RIGHT, -0.17), Vector3(1.28, 0.005, 0.20))
	if instant:
		_board.transform = to
	else:
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_board, "transform", Transform3D(Basis.IDENTITY, Vector3(1.28 if now else 0.0, 0.0, 0.42)), 0.7)
		tween.tween_property(_board, "transform", to, 0.35)
	_show()


func _show() -> void:
	MobyInnParts.allow(_yojo, is_open)
	_biscuit.visible = has_biscuit
	_ash.visible = offered > 0
	if offered > 0:
		_biscuit.material_override = Blocks.material("#4a3524 r1")


func _on_yojo(player: Player) -> void:
	if _burning:
		return
	if Hands.has(self, "shavings"):
		Hands.of(player).discard()
		_offer()
	elif offered > 0 and not has_biscuit:
		Captions.say(self, "The biscuit is gone. Yojo has not moved, and has no crumbs.")
	elif offered > 0:
		Captions.say(self, "“He never moved his lips.” He seems content.")
	else:
		Captions.say(self, "Yojo. He is small, he shines, and he has been carried a long way in a warm pocket. He likes a few shavings burnt, and a biscuit.")


func _offer() -> void:
	_burning = true
	has_biscuit = true
	_show()
	sound("hotel_match", PLACE, -8.0)
	await get_tree().create_timer(0.5, false).timeout
	sound("moby_inn_blaze", PLACE, -6.0)
	_blaze.show()
	_glow.show()
	var rise := create_tween()
	rise.tween_property(_blaze, "scale", Vector3.ONE, 0.6).from(Vector3(0.6, 0.1, 1))
	rise.parallel().tween_property(_glow, "light_energy", 1.1, 0.6)
	rise.tween_interval(3.0)
	rise.tween_property(_blaze, "scale", Vector3(0.5, 0.05, 1), 1.6)
	rise.parallel().tween_property(_glow, "light_energy", 0.0, 1.6)
	Captions.say(self, "“But what is worship?—to do the will of God.”", 3.6)
	await rise.finished
	_blaze.hide()
	_glow.hide()
	_burning = false
	offered += 1
	fact("moby_inn_yojo")
	_show()
	Captions.say(self, "You blow off the ashes and make “a polite offer of it.” He leaves it with you to think about.")
