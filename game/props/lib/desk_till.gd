class_name LibDeskTill
extends LibDeskProp
## The register for fines: two cents a day, and nobody collects. A crank rings up two cents,
## the drawer opens, and whatever is paid in is given back.

const FACE := Vector3(0, 0.455, -0.117)

var is_open := false
var is_busy := false

var _drawer: Node3D
var _crank: Node3D
var _sum: Label3D
var _coins: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group(&"lib_desk_till")
	_drawer = pivot(Vector3(0, 0.05, 0.19))
	var brass := "#b8924a r0.35 m0.55"
	part(Ironwork.join([[Ironwork.box(Vector3(0.4, 0.075, 0.02), 0.004, "#6b4a2c r0.5"), Vector3(0, 0, 0.012)], [Ironwork.box(Vector3(0.37, 0.008, 0.28), 0.0, "#5a3f28 r0.7"), Vector3(0, -0.03, -0.14)],
			[Ironwork.box(Vector3(0.008, 0.05, 0.28), 0.0, "#5a3f28 r0.7"), Vector3(-0.185, -0.008, -0.14)], [Ironwork.box(Vector3(0.008, 0.05, 0.28), 0.0, "#5a3f28 r0.7"), Vector3(0.185, -0.008, -0.14)],
			[Ironwork.box(Vector3(0.006, 0.04, 0.28), 0.0, "#5a3f28 r0.7"), Vector3(-0.06, -0.01, -0.14)], [Ironwork.box(Vector3(0.006, 0.04, 0.28), 0.0, "#5a3f28 r0.7"), Vector3(0.06, -0.01, -0.14)],
			[Ironwork.box(Vector3(0.1, 0.012, 0.12), 0.003, "#e4d9bd r0.95"), Vector3(-0.12, -0.02, -0.12)], [Ironwork.box(Vector3(0.06, 0.02, 0.012), 0.004, brass), Vector3(0, 0, 0.028)]]), Vector3.ZERO, _drawer)
	for i: int in 5:
		var coin := cylinder(0.0095, 0.0016, Vector3(0.0 + (i % 3 - 1) * 0.024, -0.024 + (i / 3) * 0.0016, -0.1 - (i % 2) * 0.03), "#9a5a34 r0.4 m0.8", _drawer)
		_coins.append(coin)
	_crank = pivot(Vector3(0.238, 0.24, -0.02))
	part(Ironwork.join([[Ironwork.spun([Vector2(0, -0.012), Vector2(0.022, -0.012), Vector2(0.022, 0.012), Vector2(0, 0.012)] as Array[Vector2], brass, 16), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)],
			[Ironwork.rod(Vector3(0.008, 0, 0), Vector3(0.008, 0.09, 0), 0.006, brass), Vector3.ZERO], [Ironwork.rod(Vector3(0.008, 0.09, 0), Vector3(0.06, 0.09, 0), 0.01, "#26201a r0.4"), Vector3.ZERO]]), Vector3.ZERO, _crank)
	# Four rows of round keys.
	var keys: Array[Array] = []
	for row: int in 3:
		for column: int in 7:
			var at := Vector3(-0.15 + column * 0.05, 0.3 - row * 0.043, 0.0 + row * 0.052)
			keys.append([Ironwork.spun([Vector2(0, 0), Vector2(0.004, 0), Vector2(0.004, 0.02), Vector2(0.0135, 0.022), Vector2(0.0135, 0.027), Vector2(0, 0.029)] as Array[Vector2], "#e8e0cc r0.35" if row < 2 else "#22355c r0.35", 12), Transform3D(Basis(Vector3.RIGHT, 0.72), at)])
	part(Ironwork.join(keys), Vector3.ZERO)
	_sum = words("0 ¢", 0.07, FACE, Color("efe4c8"), "serif_bold")
	live(func() -> String: return "" if is_busy or is_open else "Ring up a fine", Vector3(0.48, 0.42, 0.4), Vector3(0, 0.33, 0), _ring_up)
	live(func() -> String: return "" if is_busy or not is_open else "Pay two cents", Vector3(0.42, 0.1, 0.32), Vector3(0, 0.06, 0.3), _pay)
	live(func() -> String: return "" if is_busy or not is_open else "Close the drawer", Vector3(0.48, 0.42, 0.36), Vector3(0, 0.35, -0.02), func(_player: Player) -> void: _open(false))
	_show_coins()


func _show_coins() -> void:
	for i: int in _coins.size():
		_coins[i].visible = i < 1 + int(kept().get("paid", 0)) % 5


func _turn(pitch := 1.0) -> void:
	sound("lib_desk_crank", _crank.position, -5.0, pitch)
	create_tween().tween_property(_crank, "rotation:x", _crank.rotation.x + TAU, 0.5).set_trans(Tween.TRANS_SINE)


func _ring_up(_player: Player) -> void:
	is_busy = true
	_turn()
	await pause(0.5)
	_sum.text = "2 ¢"
	_open(true)
	_show_coins()
	is_busy = false
	look_again()
	Captions.say(self, LibDeskWords.next_of("till", int(kept().get("rung", 0))), 4.0)
	kept()["rung"] = int(kept().get("rung", 0)) + 1


func _open(now: bool) -> void:
	is_open = now
	sound("lib_desk_till" if now else "lib_desk_drawer_shut", Vector3(0, 0.05, 0.2), -4.0)
	create_tween().tween_property(_drawer, "position:z", 0.39 if now else 0.19, 0.25).set_trans(Tween.TRANS_BACK if now else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not now:
		_sum.text = "0 ¢"
	look_again()


func _pay(_player: Player) -> void:
	kept()["paid"] = int(kept().get("paid", 0)) + 1
	_show_coins()
	sound("lib_desk_coin", Vector3(0, 0.05, 0.3), -5.0)
	Captions.say(self, LibDeskWords.next_of("paid", int(kept().paid) - 1), 4.0)


## Works out what the overdue book owes, by itself.
func reckon() -> void:
	is_busy = true
	look_again()
	if is_open:
		_open(false)
	for i: int in 7:
		_turn(0.9 + i * 0.05)
		_sum.text = "$%.2f" % ([0.02, 7.30, 73.04, 182.62, 365.24, 547.86, 693.98][i])
		await pause(0.48)
	_sum.text = LibDeskLoans.FINE


func forgive() -> void:
	_turn(0.8)
	await pause(0.5)
	_open(true)
	_sum.text = "0 ¢"
	is_busy = false
	look_again()
