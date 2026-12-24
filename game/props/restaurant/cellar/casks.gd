class_name RestCellarCasks
extends Prop
## Five barrels on a cradle. One has a tap, one is open at the bung for the wine thief, and
## the others can be knocked on. One of them knocks back.

const TAP := Vector3(0, 0.36, 0.47)
const BUNG := Vector3(-0.38, 1.3, 0.02)

var knocks := 0

var _tap: Node3D
var _drip: MeshInstance3D
var _thief: Node3D
var _busy := false


func _ready() -> void:
	remember()
	# The tap, its glass below, and a tin that catches the drips.
	tube([Vector3(0, 0.36, 0.42), Vector3(0, 0.36, 0.51), Vector3(0, 0.33, 0.53), Vector3(0, 0.31, 0.53)] as Array[Vector3], 0.011, "#b08a45 r0.34 m0.85")
	_tap = pivot(TAP + Vector3(0, 0.02, 0.02))
	box(Vector3(0.008, 0.035, 0.008), Vector3(0, 0.012, 0), "#b08a45 r0.34 m0.85", _tap)
	rounded(Vector3(0.06, 0.012, 0.012), 0.004, Vector3(0, 0.032, 0), "#b08a45 r0.34 m0.85", _tap)
	_drip = cylinder(0.003, 0.17, Vector3(0, 0.225, 0.53), "#6a1428 r0.1 g0.15")
	_drip.visible = false
	_thief = pivot(BUNG)
	_draw_thief(_thief)
	handle("Fill a glass at the tap", Vector3(0.22, 0.24, 0.2), TAP + Vector3(0, -0.02, 0.05), _draw_wine)
	handle("Use the wine thief", Vector3(0.2, 0.5, 0.2), BUNG + Vector3(0, 0.2, 0.15), _steal)
	for i: int in 3:
		var at: Vector3 = [Vector3(-0.76, 0.38, 0.44), Vector3(0.76, 0.38, 0.44), Vector3(0.38, 0.94, 0.44)][i]
		handle("Knock on the barrel", Vector3(0.42, 0.42, 0.1), at, func(_player: Player) -> void: _knock(i, at))


func _draw_thief(root: Node3D) -> void:
	RestCellarThings.meshed(root, Shapes.lathe(PackedVector2Array([Vector2(0.004, -0.2), Vector2(0.012, -0.17), Vector2(0.013, 0.12), Vector2(0.006, 0.16), Vector2(0.005, 0.24), Vector2(0.008, 0.245)]), RestCellarGlass.clear(), 12))
	var loop_ := PackedVector3Array()
	for i: int in 13:
		loop_.append(Vector3(cos(i * TAU / 12.0) * 0.022, 0.265 + sin(i * TAU / 12.0) * 0.022, 0))
	RestCellarThings.meshed(root, Shapes.tube(loop_, 0.003, Blocks.material("#c9c8c2 r0.22 m0.95"), 6))


func _draw_wine(player: Player) -> void:
	if _busy:
		return
	_busy = true
	create_tween().tween_property(_tap, ^"rotation:y", PI / 2.0, 0.2)
	sound("hotel_tap_squeak", TAP, -14.0)
	sound("hotel_pour", TAP, -6.0)
	_drip.visible = true
	await get_tree().create_timer(1.3, false).timeout
	_drip.visible = false
	_tap.rotation.y = 0.0
	_busy = false
	Hands.of(player).take(RestCellarThings.served("wine", "Wine from the barrel", Color("6a1428"), "Purple, loud and very young. It has opinions."))


func _steal(player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("deep_cork", BUNG, -10.0)
	var dip := create_tween().set_trans(Tween.TRANS_SINE)
	dip.tween_property(_thief, ^"position:y", BUNG.y - 0.12, 0.4)
	dip.tween_callback(sound.bind("deep_plop", BUNG, -14.0, 1.3))
	dip.tween_interval(0.5)
	dip.tween_property(_thief, ^"position:y", BUNG.y + 0.16, 0.5)
	dip.tween_callback(sound.bind("hotel_pour", BUNG, -8.0, 1.3))
	dip.tween_interval(0.5)
	dip.tween_callback(func() -> void:
		_busy = false
		Hands.of(player).take(RestCellarThings.served("wine", "A thief's glass", Color("7a1a30"), "From the middle of the barrel, where he keeps his secrets.")))
	dip.tween_property(_thief, ^"position:y", BUNG.y, 0.4)


func _knock(which: int, at: Vector3) -> void:
	sound("freight_knock_wood", at, -6.0, [0.7, 0.85, 1.25][which])
	if which < 2:
		Captions.say(self, ["Full. It sounds pleased.", "Half full. Lucien says: half drunk."][which])
		return
	knocks += 1
	if knocks % 3 != 0:
		Captions.say(self, "Empty.")
		return
	await get_tree().create_timer(1.6, false).timeout
	sound("restaurant_cellar_knock_back", at, 0.0)
	Captions.say(self, "Two knocks, from inside.")


func capture() -> Variant:
	return knocks


func restore(state: Variant) -> void:
	knocks = int(state)
