class_name MobyInnWallet
extends Prop
## The seal-skin wallet. "Some thirty dollars in silver", and he halves it.

const COINS := 30

var is_out := false

var _coins: Array[MeshInstance3D] = []
var _handle: Interactable
var _is_moving := false


func _ready() -> void:
	remember()
	rounded(Vector3(0.17, 0.03, 0.11), 0.012, Vector3(0, 0.017, 0), "#4d4a44 r0.95")
	rounded(Vector3(0.172, 0.012, 0.06), 0.006, Vector3(0, 0.036, -0.022), "#5c584f r0.95")
	tube([Vector3(-0.02, 0.044, 0.01), Vector3(0, 0.045, 0.05), Vector3(0.03, 0.02, 0.07)], 0.0025, MobyInnParts.BONE)
	for i: int in COINS:
		var coin := part(HotelParts.shared("moby_inn_dollar", func() -> Array: return [HotelParts.cylinder(0.036, 0.0026, 0, 0, 0, "#b8bab8 r0.3 m0.9")]), Vector3.ZERO)
		coin.rotation = Vector3(0, i * 0.7, 0)
		_coins.append(coin)
	_handle = handle("", Vector3(0.24, 0.12, 0.24), Vector3(0, 0.05, 0.04), _on_used)
	_show()


func capture() -> Variant:
	return is_out


func restore(state: Variant) -> void:
	is_out = bool(state)
	_show()


func _on_used(_player: Player) -> void:
	if _is_moving:
		return
	is_out = not is_out
	if not is_out:
		sound("moby_inn_coins", Vector3.ZERO, -8.0, 0.8)
		Captions.say(self, "You put your half back with his. He would only halve it again.")
		_show()
		return
	_is_moving = true
	_show()
	for coin: MeshInstance3D in _coins:
		coin.hide()
	sound("moby_inn_coins", Vector3.ZERO, -6.0)
	for i: int in COINS:
		_coins[i].show()
		if i % 2 == 1:
			await get_tree().create_timer(0.07, false).timeout
	_is_moving = false
	Captions.say(self, "“Some thirty dollars in silver.” In “two equal portions”: fifteen for him, and fifteen “towards me.” He met you last night.")


func _show() -> void:
	_handle.prompt = "Put the money back" if is_out else "Open the wallet"
	for i: int in COINS:
		_coins[i].visible = is_out
		# Two heaps, one for each, of three stacks of five.
		var side := -1.0 if i % 2 == 0 else 1.0
		var k := i / 2
		_coins[i].position = Vector3(side * 0.065 + (k % 3 - 1) * 0.04, 0.0014 + (k / 3) * 0.0027, 0.085 + (k % 3 % 2) * 0.034)
