extends Prop
## A coin sorter: tip in a bag, turn the crank, read the count. It never agrees
## with the bag.

const BAG := 100

var bags := 0

var _wheel: Node3D
var _label: Label3D
var _handle: Interactable
var _loop: AudioStreamPlayer3D
var _coins: Array[MeshInstance3D] = []
var _full := false
var _running := false


func _ready() -> void:
	remember()
	rounded(Vector3(0.3, 0.05, 0.3), 0.01, Vector3(0, 0.025, 0), "#24332c r0.35 m0.3")
	cylinder(0.02, 0.26, Vector3(0, 0.17, -0.08), "steel")
	lathe([Vector2(0.03, 0), Vector2(0.05, 0.02), Vector2(0.13, 0.08), Vector2(0.135, 0.1), Vector2(0.128, 0.1), Vector2(0.04, 0.02)], Vector3(0, 0.27, -0.02), "steel")
	for i: int in 4:
		cylinder(0.02, 0.13, Vector3(-0.09 + i * 0.06, 0.11, 0.09), "#cfe0e0 r0.05 a0.25")
	var rim := lathe([Vector2(0.105, 0), Vector2(0.11, 0.01), Vector2(0.105, 0.02)], Vector3(0, 0.215, 0.01), "vault_bronze")
	rim.rotation.x = 0.3
	for i: int in 4:
		_coins.append(cylinder(0.0175, 0.1, Vector3(-0.09 + i * 0.06, 0.1, 0.09), ["#b97a4a r0.35 m1", "#c9cbc8 r0.3 m1", "#d9b04c r0.3 m1", "#c9cbc8 r0.3 m1"][i]))
	_wheel = pivot(Vector3(0.155, 0.16, 0))
	tube([Vector3.ZERO, Vector3(0.03, 0, 0), Vector3(0.03, 0.09, 0)], 0.006, "steel", _wheel)
	cylinder(0.012, 0.05, Vector3(0.055, 0.09, 0), "hotel_walnut", _wheel).rotation.z = PI / 2.0
	rounded(Vector3(0.14, 0.05, 0.02), 0.006, Vector3(0, 0.05, 0.152), "#16171a r0.4")
	_label = words("000", 0.035, Vector3(0, 0.05, 0.164), Color("f0e6c8"), "typed")
	_handle = handle("Tip in a bag of coins", Vector3(0.36, 0.4, 0.34), Vector3(0, 0.2, 0), _on_used)
	_loop = loop("loop_vault_coins", Vector3(0, 0.2, 0), -6.0, 14.0)
	_fill(0.0)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return bags


func restore(state: Variant) -> void:
	bags = int(state)


func _on_used(_player: Player) -> void:
	if _running:
		return
	if not _full:
		_full = true
		_fill(0.0)
		_label.text = "000"
		sound("vault_coins", Vector3(0, 0.3, 0), -4.0)
		Captions.say(self, "One hundred coins. It says so on the bag.")
		_handle.prompt = "Turn the crank"
		return
	_running = true
	_handle.enabled = false
	_loop.play()
	bags += 1
	var tween := create_tween()
	tween.tween_method(func(part: float) -> void:
		_wheel.rotation.x = part * TAU * 5.0
		_fill(part)
		_label.text = "%03d" % roundi(part * (BAG + 1)), 0.0, 1.0, 3.6)
	tween.tween_callback(func() -> void:
		_loop.stop()
		_running = false
		_full = false
		_handle.enabled = true
		_handle.prompt = "Tip in a bag of coins"
		sound("hotel_coin", Vector3(0, 0.1, 0.1), -8.0)
		Captions.say(self, ["One hundred and one.", "One hundred and one again.", "One hundred and one. The extra one is always warm."][mini(bags - 1, 2)]))


func _fill(part: float) -> void:
	for i: int in 4:
		var high := maxf(part * (0.5 + 0.12 * ((i * 7) % 4)), 0.01)
		_coins[i].scale.y = high
		_coins[i].position.y = 0.05 + 0.05 * high
