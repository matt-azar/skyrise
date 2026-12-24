class_name WhiteRoomSuit
extends WhiteRoomProp
## The space suit: on its stand beside the capsule, and later hung up tidily in the
## wardrobe. The helmet and gloves can be worn. One boot does not care to stand.

const CLOTH := "#d5d9ca r0.9"
const PIPING := "#4f7a5c r0.6"
const STEEL := "#a3a69f r0.45 m0.25"
const DARK := "#2b2f2e r0.6"
const TUMBLES: Array[String] = ["It would rather lie down.", "It was made by someone who had only seen the other boot.", "It stands for a moment, to be polite."]

@export var hanging := false

var helmet: WhiteRoomHelmet
var tries := 0
var boot_up := false

var _headgear: Node3D
var _gloves: Node3D
var _boot: Node3D
var _take_gloves: Interactable
var _wear: Interactable
var _lift := 0.0

static var _suit: ArrayMesh
static var _shell: ArrayMesh
static var _glove: ArrayMesh
static var _boot_mesh: ArrayMesh


func _ready() -> void:
	middle = Vector3(0, 1.1, 0)
	room_needed = 2.0
	if _suit == null:
		_suit = _build_suit()
		_shell = _build_helmet()
		_glove = _build_glove()
		_boot_mesh = _build_boot()
	_lift = 0.3 if hanging else 0.0
	part(_suit, Vector3(0, _lift, 0))
	_patch(Vector3(0.105, 1.29 + _lift, 0.163))
	handle("Read the name", Vector3(0.14, 0.08, 0.05), Vector3(0.105, 1.29 + _lift, 0.17), func(_player: Player) -> void:
		Captions.say(self, "It is very nearly a name."))
	_headgear = pivot(Vector3(0, 2.13, 0.0) if hanging else Vector3(0, 1.63, 0.01))
	part(_shell, Vector3.ZERO, _headgear)
	_wear = handle("Put on the helmet", Vector3(0.36, 0.36, 0.38), Vector3.ZERO, _put_on, _headgear)
	_gloves = pivot(Vector3(0, _lift, 0))
	for side: float in [-1.0, 1.0]:
		part(_glove, Vector3(side * 0.31, 0.8, 0.045), _gloves).scale.x = side
	_take_gloves = handle("Try on the gloves", Vector3(0.78, 0.26, 0.4), Vector3(0, 0.71 + _lift, 0.05), _use_gloves)
	part(_boot_mesh, Vector3(-0.13, 0, 0.09 if not hanging else 0.12))
	_boot = pivot(Vector3(0.13, 0, 0.1 if not hanging else 0.13))
	part(_boot_mesh, Vector3.ZERO, _boot).scale.x = -1.0
	_boot.rotation.z = -PI / 2.0
	_boot.position += Vector3(0.0, 0.06, 0.06)
	handle("Stand the boot up", Vector3(0.36, 0.2, 0.34), Vector3(0.3, 0.1, 0.18), func(_player: Player) -> void: _stand_boot())
	if hanging:
		_hanger()
	else:
		_stand()
	live()


func _process(_delta: float) -> void:
	if helmet != null and room != null and room.player_place().is_empty(): # In the elevator.
		helmet.take_off()


# --- Wearing it ---

func _put_on(player: Player) -> void:
	if helmet != null:
		return
	sound("white_room_capsule_lock", _headgear.position, -6.0)
	helmet = WhiteRoomHelmet.new(player)
	helmet.taken_off.connect(_put_back, CONNECT_DEFERRED)
	add_child(helmet)
	fact("white_room_helmet")
	_show_worn()


func _put_back() -> void:
	helmet = null
	if is_inside_tree() and not is_queued_for_deletion():
		sound("white_room_capsule_lock", _headgear.position, -10.0, 0.9)
		_show_worn()


func _use_gloves(player: Player) -> void:
	sound("white_room_capsule_cloth", Vector3(0, 0.75 + _lift, 0.1), -8.0)
	if not _gloves.visible:
		if Hands.has(self, "white_room_gloves"):
			Hands.of(player).discard()
			_gloves.visible = true
	else:
		Hands.of(player).take(_worn_gloves())
		_gloves.visible = false
	_show_worn()


func _worn_gloves() -> Held:
	var held := Held.new(&"white_room_gloves", "Space gloves", Vector3(0.3, 0.14, 0.2))
	held.verb = "Clap"
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0, -0.3, -0.5))
	var hands: Array[MeshInstance3D] = []
	for side: float in [-1.0, 1.0]:
		var hand := part(_glove, Vector3(side * 0.19, 0.0, 0.1), held)
		hand.basis = Basis.from_euler(Vector3(deg_to_rad(112), side * 0.3, 0)).scaled_local(Vector3(side, 1, 1))
		hands.append(hand)
	held.on_use = func(player: Player) -> void:
		Sounds.play(player, "white_room_capsule_clap", Vector3(0, 1.3, 0), -4.0, randf_range(0.93, 1.07))
		for i: int in 2:
			var from := (i * 2 - 1) * 0.19
			var clap := hands[i].create_tween()
			clap.tween_property(hands[i], "position:x", from * 0.42, 0.07)
			clap.tween_property(hands[i], "position:x", from, 0.18)
	return held


func _show_worn() -> void:
	_headgear.visible = helmet == null
	_wear.enabled = helmet == null
	_take_gloves.prompt = "Try on the gloves" if _gloves.visible else "Put the gloves back"
	_take_gloves.enabled = true


func _stand_boot() -> void:
	if boot_up:
		return
	boot_up = true
	tries += 1
	sound("white_room_capsule_cloth", _boot.position, -10.0)
	var home := _boot.position.y
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_boot, "rotation:z", 0.0, 0.35)
	tween.parallel().tween_property(_boot, "position:y", 0.0, 0.35)
	tween.tween_interval(1.1)
	tween.tween_property(_boot, "rotation:z", 0.06, 0.25)
	tween.tween_property(_boot, "rotation:z", -0.1, 0.35)
	tween.tween_property(_boot, "rotation:z", -PI / 2.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_boot, "position:y", home, 0.32)
	tween.tween_callback(func() -> void:
		boot_up = false
		sound("white_room_capsule_boot", _boot.position, -4.0)
		if tries % 2 == 0:
			Captions.say(self, TUMBLES[(tries / 2 - 1) % TUMBLES.size()]))


# --- Making it ---

## Somebody copied the shapes of letters without knowing that they were letters.
func _patch(at: Vector3) -> void:
	var patch := pivot(at)
	patch.rotation.x = -0.12
	rounded(Vector3(0.13, 0.044, 0.008), 0.003, Vector3.ZERO, "#e9e6d6 r0.8", patch)
	for edge: float in [-1.0, 1.0]:
		box(Vector3(0.122, 0.0015, 0.001), Vector3(0, edge * 0.018, 0.0045), PIPING, patch)
	# Each stroke is x, y, length and lean.
	for stroke: Array in [
			[-0.048, 0, 0.022, 0.0], [-0.041, 0.006, 0.013, 1.2], [-0.041, -0.007, 0.013, 1.9],
			[-0.026, 0, 0.022, 0.35], [-0.019, 0.001, 0.022, -0.1], [-0.022, 0.009, 0.01, 1.57],
			[-0.004, 0, 0.022, 0.0], [0.004, 0.0, 0.012, 1.57], [0.004, -0.0095, 0.01, 1.4], [0.011, 0.005, 0.011, 0.0],
			[0.025, 0, 0.022, -0.5], [0.029, 0.0, 0.022, 0.5],
			[0.046, 0, 0.022, 0.0], [0.046, 0.0102, 0.014, 1.57], [0.046, 0.003, 0.012, 1.57], [0.046, -0.0045, 0.01, 1.57]]:
		box(Vector3(0.0026, stroke[2], 0.0012), Vector3(stroke[0], stroke[1], 0.0046), "#26312a r0.8", patch).rotation.z = stroke[3]


func _stand() -> void:
	var kit := WhiteRoomCapsuleKit.new()
	var gold := Blocks.material("#a88f58 r0.4 m0.4")
	kit.lathe([Vector2(0.24, 0.0), Vector2(0.245, 0.012), Vector2(0.2, 0.025), Vector2(0.05, 0.035), Vector2(0.03, 0.08), Vector2(0.0, 0.08)], Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.12)), Blocks.material("#e6e8e0 r0.45"))
	kit.tube([Vector3(0, 0.03, -0.12), Vector3(0, 0.8, -0.12), Vector3(0, 1.38, -0.1), Vector3(0, 1.5, 0)], 0.014, gold)
	part(kit.finish(), Vector3.ZERO)


func _hanger() -> void:
	var kit := WhiteRoomCapsuleKit.new()
	var gold := Blocks.material("#a88f58 r0.4 m0.4")
	var shoulder := 1.4 + _lift
	kit.tube([Vector3(-0.24, shoulder - 0.05, 0), Vector3(-0.1, shoulder + 0.05, 0), Vector3(0, shoulder + 0.075, 0), Vector3(0.1, shoulder + 0.05, 0), Vector3(0.24, shoulder - 0.05, 0)], 0.012, Blocks.material("#e6e8e0 r0.45"))
	kit.tube([Vector3(0, shoulder + 0.07, 0), Vector3(0, shoulder + 0.13, 0), Vector3(0.02, shoulder + 0.15, 0), Vector3(0.0, shoulder + 0.17, -0.02), Vector3(0, shoulder + 0.15, -0.17)], 0.006, gold)
	kit.box(Vector3(1.0, 0.09, 0.02), Transform3D(Basis.IDENTITY, Vector3(0, shoulder + 0.15, -0.19)), "#e6e8e0 r0.45", 0.006)
	kit.box(Vector3(1.0, 0.025, 0.34), Transform3D(Basis.IDENTITY, Vector3(0, 1.935, -0.02)), "#e6e8e0 r0.45", 0.008)
	for side: float in [-1.0, 1.0]:
		kit.tube([Vector3(side * 0.42, 1.8, -0.18), Vector3(side * 0.42, 1.84, -0.06), Vector3(side * 0.42, 1.92, 0.06)], 0.008, gold)
	part(kit.finish(), Vector3.ZERO)


static func _build_suit() -> ArrayMesh:
	var kit := WhiteRoomCapsuleKit.new()
	var cloth := WhiteRoomCapsuleKit.shader("capsule_quilt")
	var smooth := Blocks.material(CLOTH)
	var piping := Blocks.material(PIPING)
	var steel := Blocks.material(STEEL)
	kit.ball(Vector3(0.44, 0.5, 0.3), Vector3(0, 1.2, 0), cloth)
	kit.ball(Vector3(0.38, 0.4, 0.28), Vector3(0, 0.98, 0), cloth)
	kit.lathe([Vector2(0.185, 0.0), Vector2(0.196, 0.012), Vector2(0.196, 0.034), Vector2(0.185, 0.046)], Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, 0.76)), Vector3(0, 0.985, 0)), piping)
	kit.lathe([Vector2(0.125, 0.0), Vector2(0.13, 0.015), Vector2(0.13, 0.04), Vector2(0.115, 0.05), Vector2(0.1, 0.05), Vector2(0.1, 0.0)], Transform3D(Basis.IDENTITY, Vector3(0, 1.42, 0.005)), steel)
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(side * 0.2, 1.35, 0)
		var elbow := Vector3(side * 0.285, 1.09, 0.0)
		var wrist := Vector3(side * 0.31, 0.83, 0.045)
		kit.limb(shoulder, elbow, 0.085, 0.07, cloth)
		kit.limb(elbow, wrist, 0.072, 0.055, cloth)
		kit.lathe([Vector2(0.056, 0), Vector2(0.06, 0.006), Vector2(0.06, 0.022), Vector2(0.056, 0.028)], Transform3D(Basis.IDENTITY, wrist + Vector3.UP * -0.03), steel, 24)
		var hip := Vector3(side * 0.095, 0.93, 0)
		var knee := Vector3(side * 0.12, 0.6, 0.02)
		var ankle := Vector3(side * 0.13, 0.3, 0.02)
		kit.limb(hip, knee, 0.105, 0.085, cloth)
		kit.limb(knee, ankle, 0.087, 0.07, cloth)
		kit.lathe([Vector2(0.071, 0), Vector2(0.075, 0.006), Vector2(0.075, 0.022), Vector2(0.071, 0.028)], Transform3D(Basis.IDENTITY, ankle + Vector3.UP * -0.03), steel, 24)
		# Piping down the arms and legs, and over the shoulders.
		kit.tube([Vector3(side * 0.13, 1.42, 0.06), Vector3(side * 0.22, 1.42, 0.02), shoulder + Vector3(side * 0.082, 0, 0), elbow + Vector3(side * 0.072, 0, 0), wrist + Vector3(side * 0.057, 0, 0)], 0.007, piping, 8)
		kit.tube([Vector3(side * 0.19, 0.98, 0), hip + Vector3(side * 0.103, -0.08, 0), knee + Vector3(side * 0.087, 0, 0), ankle + Vector3(side * 0.071, 0, 0)], 0.007, piping, 8)
		kit.box(Vector3(0.12, 0.1, 0.03), Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(side * 0.105, 0.77, 0.095)), CLOTH, 0.012) # Pockets.
	kit.tube([Vector3(0, 1.4, 0.115), Vector3(0, 1.3, 0.142), Vector3(0, 1.2, 0.152), Vector3(0, 1.05, 0.146)], 0.006, piping, 8)
	# A small breathing pack worn low on the right, with one hose to the collar.
	kit.box(Vector3(0.12, 0.15, 0.07), Transform3D(Basis.IDENTITY, Vector3(-0.105, 1.14, 0.165)), "#c3c8b8 r0.55", 0.018)
	for i: int in 2:
		kit.ball(Vector3(0.028, 0.028, 0.02), Vector3(-0.13 + i * 0.05, 1.175, 0.2), Blocks.material("#b8762a r0.4"))
	kit.box(Vector3(0.08, 0.025, 0.01), Transform3D(Basis.IDENTITY, Vector3(-0.105, 1.115, 0.198)), DARK, 0.003)
	kit.tube([Vector3(-0.1, 1.21, 0.17), Vector3(-0.1, 1.28, 0.2), Vector3(-0.09, 1.36, 0.19), Vector3(-0.07, 1.42, 0.13), Vector3(-0.065, 1.44, 0.1)], 0.014, Blocks.material(DARK))
	kit.ball(Vector3(0.34, 0.42, 0.14), Vector3(0, 1.22, -0.14), smooth)
	return kit.finish()


static func _build_helmet() -> ArrayMesh:
	var kit := WhiteRoomCapsuleKit.new()
	var shell := Blocks.material("#dcddcf r0.4")
	kit.ball(Vector3(0.33, 0.35, 0.36), Vector3.ZERO, shell)
	# A broad letterbox of a visor, with a green brow.
	kit.ball(Vector3(0.302, 0.19, 0.3), Vector3(0, 0.005, 0.052), Blocks.material("#1d2b25 r0.06"))
	var brow: Array[Vector3] = []
	var chin: Array[Vector3] = []
	for i: int in 17:
		var a := lerpf(-1.25, 1.25, i / 16.0)
		brow.append(Vector3(sin(a) * 0.158, 0.082 - 0.035 * absf(a), 0.01 + cos(a) * 0.158))
		chin.append(Vector3(sin(a) * 0.158, -0.075 + 0.035 * absf(a), 0.01 + cos(a) * 0.158))
	kit.tube(brow, 0.013, Blocks.material(PIPING))
	kit.tube(chin, 0.01, Blocks.material(PIPING))
	for side: float in [-1.0, 1.0]:
		kit.lathe([Vector2(0.05, 0.0), Vector2(0.05, 0.018), Vector2(0.035, 0.028), Vector2(0.0, 0.028)], Transform3D(Basis(Vector3.BACK, -side * PI / 2.0), Vector3(side * 0.15, 0.0, -0.015)), Blocks.material("#b8762a r0.5"))
	kit.lathe([Vector2(0.12, 0.0), Vector2(0.126, 0.01), Vector2(0.126, 0.03), Vector2(0.115, 0.05)], Transform3D(Basis.IDENTITY, Vector3(0, -0.165, 0)), Blocks.material(STEEL))
	return kit.finish()


## A left hand hanging down from the wrist at the origin.
static func _build_glove() -> ArrayMesh:
	var kit := WhiteRoomCapsuleKit.new()
	var cloth := Blocks.material("#c9cebd r0.85")
	var tips := Blocks.material(PIPING)
	kit.lathe([Vector2(0.05, -0.05), Vector2(0.056, -0.02), Vector2(0.056, 0.01), Vector2(0.05, 0.02)], Transform3D.IDENTITY, tips, 20)
	kit.ball(Vector3(0.06, 0.13, 0.105), Vector3(0, -0.09, 0.0), cloth)
	for i: int in 4:
		var from := Vector3(0, -0.13, -0.036 + i * 0.024)
		var to := from + Vector3(-0.012, -0.06 + 0.006 * absf(i - 1.5), (i - 1.5) * 0.006)
		kit.limb(from, to, 0.0145, 0.0135, cloth)
		kit.ball(Vector3.ONE * 0.029, to, tips)
	kit.limb(Vector3(0, -0.07, 0.04), Vector3(-0.012, -0.12, 0.074), 0.017, 0.014, cloth)
	kit.ball(Vector3.ONE * 0.03, Vector3(-0.012, -0.12, 0.074), tips)
	return kit.finish()


static func _build_boot() -> ArrayMesh:
	var kit := WhiteRoomCapsuleKit.new()
	var cloth := Blocks.material("#c9cebd r0.8")
	kit.lathe([Vector2(0.066, 0.03), Vector2(0.07, 0.1), Vector2(0.066, 0.2), Vector2(0.074, 0.25), Vector2(0.074, 0.275), Vector2(0.062, 0.275), Vector2(0.055, 0.2), Vector2(0, 0.19)], Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.05)), cloth)
	kit.ball(Vector3(0.13, 0.14, 0.29), Vector3(0, 0.07, 0.03), cloth)
	kit.box(Vector3(0.125, 0.03, 0.29), Transform3D(Basis.IDENTITY, Vector3(0, 0.015, 0.025)), DARK, 0.012)
	kit.lathe([Vector2(0.075, 0.0), Vector2(0.079, 0.008), Vector2(0.075, 0.016)], Transform3D(Basis.IDENTITY, Vector3(0, 0.235, -0.05)), Blocks.material(PIPING))
	kit.tube([Vector3(-0.06, 0.1, 0.03), Vector3(0, 0.147, 0.05), Vector3(0.06, 0.1, 0.03)], 0.009, Blocks.material(PIPING), 8)
	return kit.finish()
