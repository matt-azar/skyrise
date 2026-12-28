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
	const SKIN := "#4d4a44 r0.95"
	const FLAP := "#5c584f r0.95"
	const THREAD := "#b8ae94 r0.9"
	var made := pivot(Vector3.ZERO)
	rounded(Vector3(0.17, 0.028, 0.11), 0.012, Vector3(0, 0.015, 0), SKIN, made)
	# The flap comes over from the back to a rounded tongue, stitched along its edge.
	var edge := PackedVector2Array([Vector2(-0.085, -0.035), Vector2(0.085, -0.035), Vector2(0.085, 0.008), Vector2(0.056, 0.03), Vector2(0.02, 0.04), Vector2(-0.02, 0.04), Vector2(-0.056, 0.03), Vector2(-0.085, 0.008)])
	part(Shapes.prism(edge, 0.006, Blocks.material(FLAP)), Vector3(0, 0.032, -0.02), made).rotation.x = PI / 2.0
	for k: int in range(2, edge.size()):
		var from := edge[k] * 0.9
		var to := edge[(k + 1) % edge.size()] * 0.9 if k + 1 < edge.size() else Vector2(-0.0765, -0.0315)
		var steps := maxi(1, int(from.distance_to(to) / 0.019))
		for s: int in steps:
			var at := from.lerp(to, (s + 0.5) / steps)
			box(Vector3(0.009, 0.0008, 0.0012), Vector3(at.x, 0.0354, at.y - 0.02), THREAD, made).rotation.y = -(to - from).angle()
	for s: int in 8:
		box(Vector3(0.01, 0.0014, 0.0008), Vector3(-0.063 + s * 0.018, 0.014, 0.0552), THREAD, made)
	# A thong and a bone toggle hold it shut.
	tube([Vector3(0, 0.037, 0.004), Vector3(0, 0.038, 0.022), Vector3(0.004, 0.03, 0.054), Vector3(0.006, 0.016, 0.057)], 0.0018, SKIN, made)
	cylinder(0.0045, 0.03, Vector3(0, 0.0395, 0.012), MobyInnParts.BONE, made).rotation.z = PI / 2.0
	HauntedSleep.fuse(made)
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
		Captions.say(self, "You put your half back.")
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
	Captions.say(self, "“Some thirty dollars in silver.” In “two equal portions”: fifteen for him, and fifteen “towards me.”")


func _show() -> void:
	_handle.prompt = "Put the money back" if is_out else "Open the wallet"
	for i: int in COINS:
		_coins[i].visible = is_out
		# Two heaps, one for each, of three stacks of five.
		var side := -1.0 if i % 2 == 0 else 1.0
		var k := i / 2
		_coins[i].position = Vector3(side * 0.065 + (k % 3 - 1) * 0.04, 0.0014 + (k / 3) * 0.0027, 0.085 + (k % 3 % 2) * 0.034)
