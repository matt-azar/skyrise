extends "res://game/props/mall/video/shop.gd"
## The game console in front of the store, with whichever cartridge is in it.

const Carts := preload("res://game/props/mall/video/carts.gd")
const ScreenOf := preload("res://game/props/mall/video/console_screen.gd")
const SLOT := Vector3(0, 0.36, 0.42)

var inside := ""
var clean := false

var _screen: ScreenOf
var _cart: Node3D
var _slot: Interactable


func _ready() -> void:
	remember()
	_screen = ScreenOf.new()
	_screen.name = "Screen"
	_screen.position = Vector3(0, 0.79, 0.262)
	_screen.screen_size = Vector2(0.6, 0.45)
	add_child(_screen)
	lamp(Vector3(0, 0.8, 0.8), Color("b0a0ff"), 0.35, 2.2)
	_slot = handle("Put in a cartridge", Vector3(0.34, 0.16, 0.24), SLOT, _use)


func capture() -> Variant:
	return {"cart": inside, "clean": clean}


func restore(state: Variant) -> void:
	if state is Dictionary and not String(state.get("cart", "")).is_empty():
		_insert(String(state.cart), bool(state.clean))


func _process(_delta: float) -> void:
	var player := visitor()
	if player == null or player.target != _slot:
		return
	var held := Hands.carried(self)
	if not inside.is_empty():
		_slot.prompt = "Take out " + Carts.title(inside)
	else:
		_slot.prompt = "Put in " + held.title if held != null and String(held.id).begins_with("cart:") else "Put in a cartridge"


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	if not inside.is_empty():
		var out := Carts.hold(inside)
		out.data["clean"] = false # The dust gets back in.
		inside = ""
		if _cart != null:
			_cart.queue_free()
			_cart = null
		_screen.show_game(null)
		sound("mall_v_cart", SLOT, -6.0, 1.15)
		Hands.of(player).take(out)
	elif held != null and String(held.id).begins_with("cart:"):
		_insert(held.data.cart, bool(held.data.clean))
		Hands.of(player).discard()
		sound("mall_v_cart", SLOT, -4.0)
		if not clean:
			Captions.say(self, "A gray screen, and a square that thinks it is a letter. The contacts are dusty.")
	else:
		sound("click", SLOT, -8.0)
		Captions.say(self, "Nothing in it. The cartridges are on the rack.")


func _insert(id: String, is_clean: bool) -> void:
	inside = id
	clean = is_clean
	_cart = pivot(SLOT + Vector3(0, 0.0, -0.02))
	Carts.build(_cart, id)
	_screen.show_game(Carts.game(id) if clean else null, not clean, id)
