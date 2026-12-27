class_name CasinoBackHoard
extends Prop
## Inside the vault: what can be handled on the shelves, and a drawer with the chips that Ivy
## left on deposit.

const DRAWER := Vector3(0, 0.66, -1.51)
const PULL := 0.3
const HELD: Array[int] = [1500, 1500, 1500, 1500, 1500, 420]

var is_open := false

var _drawer: Node3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	_drawer = pivot(DRAWER)
	var art := BowlingAssembly.new()
	var wood := "#5a3620 r0.5"
	art.rounded(Vector3(0.66, 0.2, 0.018), 0.004, Vector3.ZERO, wood)
	art.box(Vector3(0.62, 0.006, 0.36), Vector3(0, -0.085, -0.19), wood)
	art.box(Vector3(0.62, 0.12, 0.006), Vector3(0, -0.025, -0.37), wood)
	for side: float in [-1.0, 1.0]:
		art.box(Vector3(0.006, 0.12, 0.36), Vector3(side * 0.307, -0.025, -0.19), wood)
	for y: float in [-0.082, 0.082]:
		art.rounded(Vector3(0.63, 0.012, 0.008), 0.003, Vector3(0, y, 0.011), wood)
	for x: float in [-0.309, 0.309]:
		art.rounded(Vector3(0.012, 0.152, 0.008), 0.003, Vector3(x, 0, 0.011), wood)
	art.rounded(Vector3(0.14, 0.05, 0.004), 0.002, Vector3(0, 0.045, 0.011), "#ecdcb6 r0.6")
	art.text("IVY", 0.03, Vector3(0, 0.045, 0.0135), "#2a211a r0.6", "typed")
	art.rounded(Vector3(0.12, 0.014, 0.02), 0.005, Vector3(0, -0.03, 0.018), "#d9a441 r0.35 m0.6")
	part(art.build(), Vector3.ZERO, _drawer)
	for i: int in HELD.size():
		var stack := HotelChipStack.new()
		stack.position = Vector3(-0.25 + i * 0.09, -0.082, -0.16)
		_drawer.add_child(stack)
		stack.show_amount(HELD[i])
	_handle = handle("", Vector3(0.66, 0.2, 0.05), Vector3(0, 0, 0.01), func(_player: Player) -> void: pull(), _drawer)
	handle("Lift a gold bar", Vector3(0.5, 0.4, 0.9), Vector3(-1.98, 1.5, 0.3), _lift).name = "Bars"
	handle("Run a hand through the coin", Vector3(0.5, 0.3, 0.5), Vector3(1.42, 0.56, 1.55), func(_player: Player) -> void:
		sound("casino_back_coins", Vector3(1.42, 0.55, 1.55), -2.0, randf_range(0.9, 1.05))
		Captions.say(self, "The tub is full of silver dollars.", 3.5)).name = "Coin"
	_show(true)


func capture() -> Variant:
	return {"open": is_open}


func restore(state: Variant) -> void:
	is_open = bool(state.get("open", false))
	_show(true)


## Opens the drawer, or shuts it.
func pull() -> void:
	is_open = not is_open
	sound("casino_back_drawer", DRAWER, -6.0, 1.0 if is_open else 1.15)
	_show()
	if is_open:
		Captions.say(self, "On deposit for Ivy: 7,920 chips.", 4.0)


func _show(instant := false) -> void:
	if _tween != null:
		_tween.kill()
	_tween = null
	_handle.prompt = "Shut the drawer" if is_open else "Open the drawer"
	var to := DRAWER.z + (PULL if is_open else 0.0)
	if instant:
		_drawer.position.z = to
		return
	_tween = create_tween()
	_tween.tween_property(_drawer, "position:z", to, 0.35).set_trans(Tween.TRANS_SINE)


func _lift(player: Player) -> void:
	var bar := Held.new(&"gold_bar", "Gold bar", Vector3(0.24, 0.06, 0.1))
	var mesh := MeshInstance3D.new()
	mesh.mesh = Shapes.prism(PackedVector2Array([Vector2(-0.045, 0), Vector2(0.045, 0), Vector2(0.034, 0.05), Vector2(-0.034, 0.05)]), 0.24, Blocks.material("#e0b04a r0.28 m0.9"))
	mesh.rotation.y = PI / 2.0
	bar.add_child(mesh)
	bar.verb = "Scratch it"
	bar.pose = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.14, -0.26, -0.46))
	bar.on_use = func(_who: Player) -> void:
		Sounds.play(bar, "casino_back_chip", Vector3.ZERO, -4.0, 0.6)
		Captions.say(bar, "There is maple under the gold paint.", 4.0)
	Hands.of(player).take(bar)
	sound("casino_back_chip", Vector3(-1.98, 1.5, 0.3), -4.0, 0.5)
	Captions.say(self, "The bar is lighter than gold.", 3.0)
