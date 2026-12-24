class_name LullKitchenTable
extends Prop
## Mrs. Tibbs's work table: batter to mix, chicken to flour, and a board to chop on.
## The cook stands on the side the origin faces.

const TOP := 0.9
const BOWL := Vector3(-0.1, TOP, 0.14)
const TRAY := Vector3(0.74, TOP, 0.12)
const BOARD := Vector3(-0.76, TOP, 0.12)
const BASKET := Vector3(-0.2, TOP, -0.3)
const SIFTER := Vector3(0.28, TOP, -0.02)
const LADLES := 4
const GOES: Dictionary[String, String] = {"flour": "Sifted. Salt, sugar and baking powder are in with it.", "eggs": "Two.", "milk": "To the blue line. There is a blue line.", "butter": "Melted, and more than you’d think."}
const VEGETABLES: Dictionary[String, Vector3] = {"onion": Vector3(-0.98, TOP, -0.3), "potato": Vector3(-0.76, TOP, -0.33), "tomato": Vector3(-0.56, TOP, -0.31)}

## What is in the bowl.
var went_in: Array[String] = []
## 0 is lumps, 1 is right and 2 is beaten to death.
var mixed := 0.0
var ladles := 0
var has_basket := false
## What is on the board, and how far it is chopped.
var on_board: Array[String] = []
var chops := 0

var station_: PropStation

var _batter: MeshInstance3D
var _bits: Node3D
var _beater: Node3D
var _crank: Node3D
var _wires: Array[Node3D] = []
var _whirr: AudioStreamPlayer3D
var _bowl_handle: Interactable
var _sifter: Node3D
var _sifter_handle: Interactable
var _basket: Node3D
var _basket_handle: Interactable
var _goods: Dictionary[String, Interactable] = {}
var _tray_handle: Interactable
var _board_handle: Interactable
var _knife: Node3D
var _chopped: Node3D
var _dust: CPUParticles3D
var _busy := false
var _told := -1


func _ready() -> void:
	remember()
	_add_bowl()
	_add_sifter()
	_add_basket()
	_add_tray()
	_add_board()
	Blocks.light_from_probes(self)
	set_process(false)
	var clock := Timer.new()
	clock.wait_time = 0.15
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		if HotelFood.is_near(self, 5.0):
			_refresh())
	add_child(clock)
	_show()


# --- Batter


func _add_bowl() -> void:
	part(PenthouseLarder.cached("lull_mixing_bowl", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.075, 0.008), Vector2(0.13, 0.075), Vector2(0.148, 0.13), Vector2(0.155, 0.135), Vector2(0.153, 0.145), Vector2(0.141, 0.142), Vector2(0.12, 0.076), Vector2(0.066, 0.014), Vector2(0, 0.012)], "#e2c66e r0.25", 32), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0.1385, 0.094), Vector2(0.142, 0.1), Vector2(0.1425, 0.104)], "#f2ead6 r0.25", 32), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0.1435, 0.11), Vector2(0.147, 0.116), Vector2(0.1475, 0.12)], "#f2ead6 r0.25", 32), Vector3.ZERO]])), BOWL)
	_batter = part(PenthouseLarder.cached("lull_batter_top", func() -> Mesh: return PenthouseLarder.disc(1.0, 0.004, "#ffffff")), BOWL)
	_bits = pivot(BOWL)
	_beater = pivot(BOWL + Vector3(0.02, 0.02, 0))
	_beater.rotation.z = -0.12
	part(PenthouseLarder.cached("lull_beater", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.018, 0.2, 0.006), 0.002, LullKitchenFood.NICKEL), Vector3(0, 0.2, 0)],
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.012, 0.004), Vector2(0.015, 0.03), Vector2(0.012, 0.07), Vector2(0.014, 0.09), Vector2(0, 0.096)], "#d9694f r0.4", 14), Vector3(0, 0.295, 0)],
		[PenthouseLarder.disc(0.006, 0.035, LullKitchenFood.NICKEL), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, 0.23, 0.015))]])), Vector3.ZERO, _beater)
	_crank = pivot(Vector3(0, 0.23, 0.022), _beater)
	part(PenthouseLarder.cached("lull_beater_wheel", func() -> Mesh:
		var parts: Array = [[PenthouseLarder.disc(0.012, 0.012, LullKitchenFood.NICKEL), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3.ZERO)], [PenthouseLarder.disc(0.007, 0.03, "#d9694f r0.4"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, -0.034, 0.02))]]
		var rim: Array[Vector3] = []
		for i: int in 25:
			rim.append(Vector3(sin(TAU * i / 24.0), cos(TAU * i / 24.0), 0) * 0.04)
		parts.append([PenthouseLarder.bent(rim, 0.004, LullKitchenFood.NICKEL, 6), Vector3.ZERO])
		for i: int in 3:
			parts.append([PenthouseLarder.slab(Vector3(0.007, 0.08, 0.003), 0.001, LullKitchenFood.NICKEL), PenthouseLarder.tilted(Vector3(0, 0, PI * i / 3.0), Vector3.ZERO)])
		return PenthouseLarder.gather(parts)), Vector3.ZERO, _crank)
	for side: float in [-1.0, 1.0]:
		var wires := pivot(Vector3(side * 0.018, 0.045, 0), _beater)
		part(PenthouseLarder.cached("lull_beater_wires", func() -> Mesh:
			var parts: Array = [[PenthouseLarder.disc(0.003, 0.13, LullKitchenFood.NICKEL), Vector3(0, 0.065, 0)]]
			for i: int in 2:
				parts.append([PenthouseLarder.bent([Vector3(0.003, 0.055, 0), Vector3(0.022, 0.03, 0), Vector3(0.024, -0.015, 0), Vector3(0, -0.032, 0), Vector3(-0.024, -0.015, 0), Vector3(-0.022, 0.03, 0), Vector3(-0.003, 0.055, 0)], 0.0022, LullKitchenFood.NICKEL, 5), Transform3D(Basis(Vector3.UP, PI / 2.0 * i), Vector3.ZERO)])
			return PenthouseLarder.gather(parts)), Vector3.ZERO, wires).rotation.y = 0.8 if side > 0 else 0.0
		_wires.append(wires)
	_whirr = loop("loop_jazz_kitchen_beater", BOWL + Vector3.UP * 0.2, -9.0, 9.0)
	station_ = station("Beat the batter", "[Space]  Turn the beater      [Esc]  Step away", Vector3(0.12, 0.2, 0.14), BOWL + Vector3(0.02, 0.3, 0), BOWL + Vector3(0, 0.62, 0.4), BOWL + Vector3(0, 0.08, 0))
	station_.field_of_view = 52.0
	station_.began.connect(func() -> void:
		_told = -1
		set_process(true))
	_bowl_handle = handle("", Vector3(0.32, 0.13, 0.32), BOWL + Vector3(0, 0.07, 0), _use_bowl)


func _add_sifter() -> void:
	part(PenthouseLarder.cached("lull_flour_bin", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.115, 0), Vector2(0.118, 0.006), Vector2(0.118, 0.25), Vector2(0.112, 0.25), Vector2(0.11, 0.2), Vector2(0, 0.2)], "#e9e0c8 r0.25", 28), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0.1175, 0.05), Vector2(0.119, 0.053), Vector2(0.119, 0.062), Vector2(0.1175, 0.065)], "#d9694f r0.3", 28), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0.1175, 0.205), Vector2(0.119, 0.208), Vector2(0.119, 0.217), Vector2(0.1175, 0.22)], "#d9694f r0.3", 28), Vector3.ZERO],
		[PenthouseLarder.orb(Vector3(0.21, 0.05, 0.21), "#fbf8f0 r0.95", 18), Vector3(0, 0.2, 0)]])), Vector3(0.28, TOP, -0.29))
	words("FLOUR", 0.042, Vector3(0.28, TOP + 0.135, -0.1695), Color("1c2a5a"), "deco")
	_sifter = pivot(SIFTER)
	part(PenthouseLarder.cached("lull_sifter", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0.05, 0), Vector2(0.056, 0.0), Vector2(0.056, 0.12), Vector2(0.059, 0.123), Vector2(0.053, 0.123), Vector2(0.052, 0.01)], "#b9bab4 r0.35 m0.85", 24), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0, 0.075), Vector2(0.053, 0.075)], "#fbf8f0 r0.95", 20), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(0.055, 0.105, 0), Vector3(0.1, 0.1, 0), Vector3(0.105, 0.045, 0), Vector3(0.055, 0.03, 0)], 0.006, "#d9694f r0.4", 8), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(-0.055, 0.05, 0), Vector3(-0.075, 0.05, 0), Vector3(-0.075, 0.05, 0.035)], 0.003, "#b9bab4 r0.35 m0.85", 6), Vector3.ZERO],
		[PenthouseLarder.orb(Vector3.ONE * 0.016, "#d9694f r0.4", 10), Vector3(-0.075, 0.05, 0.043)]])), Vector3.ZERO, _sifter)
	_sifter_handle = handle("Sift in the flour", Vector3(0.19, 0.15, 0.14), SIFTER + Vector3(0.02, 0.07, 0), func(_player: Player) -> void: _add("flour"))
	_dust = LullKitchenRange.wisp(self, BOWL + Vector3(0, 0.22, 0), 0.05, 26, Color(1, 0.98, 0.93))
	_dust.direction = Vector3.DOWN
	_dust.gravity = Vector3(0, -0.8, 0)
	_dust.lifetime = 0.5


func _add_basket() -> void:
	_basket = pivot(BASKET)
	part(PenthouseLarder.cached("lull_basket", basket_mesh), Vector3.ZERO, _basket)
	for goods: Array in [["eggs", "Crack in two eggs", Vector3(-0.105, 0.05, 0), Vector3(0.12, 0.11, 0.17)], ["milk", "Pour in the milk", Vector3(0.02, 0.11, 0), Vector3(0.1, 0.24, 0.12)], ["butter", "Add the butter", Vector3(0.12, 0.05, 0), Vector3(0.11, 0.1, 0.16)]]:
		_goods[goods[0]] = handle(goods[1], goods[3], goods[2], func(player: Player) -> void:
			if goods[0] == "eggs" and (went_in.has("eggs") or ladles > 0 or _is_mixed()):
				Hands.of(player).take(PenthouseLarder.make("egg")) # For the pan.
				return
			_add(goods[0]), _basket)
	_basket_handle = handle("", Vector3(0.4, 0.09, 0.24), BASKET + Vector3.UP * 0.045, func(player: Player) -> void:
		if Hands.has(self, "lull_basket"):
			Hands.of(player).discard()
			has_basket = true
			sound("jazz_kitchen_plate", BASKET, -12.0, 0.7)
			_show()
		else:
			Captions.say(self, "Room for the basket. Eggs, milk and butter are in the refrigerator."))


## The wire basket with the morning's eggs, milk and butter in it.
static func basket_mesh() -> Mesh:
	var wire := "#8a8c88 r0.4 m0.85"
	var parts: Array = [[PenthouseLarder.slab(Vector3(0.36, 0.004, 0.2), 0.001, wire), Vector3(0, 0.003, 0)]]
	for high: float in [0.035, 0.075]:
		parts.append([PenthouseLarder.bent([Vector3(-0.18, high, -0.1), Vector3(0.18, high, -0.1), Vector3(0.18, high, 0.1), Vector3(-0.18, high, 0.1), Vector3(-0.18, high, -0.1)], 0.0025, wire, 5), Vector3.ZERO])
	for i: int in 9:
		for side: float in [-0.1, 0.1]:
			parts.append([Blocks.box_mesh(Vector3(0.003, 0.074, 0.003), wire), Vector3(-0.16 + i * 0.04, 0.038, side)])
	parts.append([PenthouseLarder.bent([Vector3(-0.18, 0.075, 0), Vector3(-0.17, 0.19, 0), Vector3(-0.1, 0.27, 0), Vector3(0.1, 0.27, 0), Vector3(0.17, 0.19, 0), Vector3(0.18, 0.075, 0)], 0.0035, wire, 6), Vector3.ZERO])
	var egg := PenthouseLarder.turned([Vector2(0, 0), Vector2(0.012, 0.002), Vector2(0.021, 0.012), Vector2(0.0225, 0.024), Vector2(0.019, 0.04), Vector2(0.01, 0.052), Vector2(0, 0.056)], "#e4cfae r0.55", 14)
	for i: int in 6:
		parts.append([egg, PenthouseLarder.tilted(Vector3(0.3 * sin(i * 2.0), 0, 0.3 * cos(i * 3.0)), Vector3(-0.14 + (i % 2) * 0.055, 0.006, -0.055 + (i / 2) * 0.055))])
	parts.append([PenthouseLarder.turned([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.041, 0.006), Vector2(0.041, 0.13), Vector2(0.021, 0.19), Vector2(0.021, 0.214), Vector2(0.025, 0.218), Vector2(0.025, 0.23), Vector2(0, 0.231)], "#f1ecdf r0.12", 22), Vector3(0.02, 0.006, 0)])
	parts.append([PenthouseLarder.disc(0.022, 0.006, "#d9694f r0.6"), Vector3(0.02, 0.239, 0)])
	parts.append([PenthouseLarder.slab(Vector3(0.075, 0.012, 0.14), 0.004, "#dfeaea r0.08"), Vector3(0.12, 0.011, 0)])
	parts.append([PenthouseLarder.slab(Vector3(0.055, 0.04, 0.11), 0.005, "#f2d870 r0.4"), Vector3(0.12, 0.036, 0)])
	return PenthouseLarder.gather(parts)


static func basket_held() -> Held:
	var held := Held.new(&"lull_basket", "Eggs, milk and butter", Vector3(0.36, 0.27, 0.2))
	held.pose = Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.08, -0.46, -0.6))
	held.mass = 1.0
	PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_basket", basket_mesh), Vector3.ZERO, held)
	return held


func _is_mixed() -> bool:
	return went_in.size() == GOES.size() and mixed > 0.3


func _add(what: String) -> void:
	if _busy:
		return
	if ladles > 0 and _is_mixed():
		Captions.say(self, "There’s batter in the bowl. Use that first.")
		return
	if what in went_in:
		Captions.say(self, "That’s in already.")
		return
	_busy = true
	if what == "flour":
		_dust.emitting = true
		sound("jazz_kitchen_sift", BOWL, -8.0)
		var shake := create_tween()
		shake.tween_property(_sifter, "position", BOWL + Vector3(0, 0.24, 0), 0.3)
		for i: int in 6:
			shake.tween_property(_sifter, "position:x", BOWL.x + (0.02 if i % 2 else -0.02), 0.14)
		shake.tween_property(_sifter, "position", SIFTER, 0.3)
		await get_tree().create_timer(1.3, false).timeout
		_dust.emitting = false
	else:
		sound({"eggs": "jazz_kitchen_egg", "milk": "penthouse_kitchen_pour", "butter": "moby_town_splat"}[what], BOWL, -9.0)
		await get_tree().create_timer(0.5, false).timeout
	if not is_inside_tree():
		return
	_busy = false
	went_in.append(what)
	ladles = LADLES if went_in.size() == GOES.size() else 0
	mixed = 0.0
	Captions.say(self, GOES[what] if went_in.size() < GOES.size() else "That’s everything. Beat it, but leave some lumps.")
	_show()


func _use_bowl(player: Player) -> void:
	if ladles > 0 and _is_mixed():
		if Hands.has(self, "lull_batter"):
			Captions.say(self, "One ladle at a time.")
			return
		ladles -= 1
		sound("moby_town_splat", BOWL, -18.0, 0.8)
		Hands.of(player).take(ladle_held(mixed))
		if ladles == 0:
			went_in.clear()
			mixed = 0.0
		_show()
	elif went_in.is_empty():
		Captions.say(self, "A clean bowl. Flour, two eggs, milk, butter." if has_basket else "A clean bowl. The eggs, milk and butter are in the refrigerator.")
	elif went_in.size() < GOES.size():
		var missing := PackedStringArray()
		for what: String in GOES:
			if what not in went_in:
				missing.append(what)
		Captions.say(self, "It still wants %s." % " and ".join(missing) if missing.size() < 3 else "It still wants most things.")
	else:
		station_.use(player)


static func ladle_held(how: float) -> Held:
	var held := Held.new(&"lull_batter", "Ladle of batter", Vector3(0.1, 0.07, 0.3))
	held.data = {"mixed": how}
	held.pose = Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.16, -0.26, -0.48))
	PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_ladle", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.025, 0.003), Vector2(0.041, 0.017), Vector2(0.045, 0.036), Vector2(0.043, 0.036), Vector2(0.038, 0.018), Vector2(0, 0.006)], "#c9c8c4 r0.25 m0.95", 22), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0, 0.029), Vector2(0.0425, 0.029)], "#f0deac r0.3", 18), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(0, 0.034, 0.043), Vector3(0, 0.07, 0.1), Vector3(0, 0.11, 0.24)], 0.005, "#c9c8c4 r0.25 m0.95", 7), Vector3.ZERO]])), Vector3.ZERO, held)
	return held


func _process(delta: float) -> void:
	var turning := station_.is_held() and ladles > 0
	if turning:
		mixed = minf(mixed + delta / 5.0, 2.0)
		_crank.rotation.z -= delta * 11.0
		for i: int in 2:
			_wires[i].rotation.y += delta * 38.0 * (1.0 if i == 0 else -1.0)
		_beater.position = BOWL + Vector3(0.045 * sin(mixed * 9.0), 0.02, 0.04 * cos(mixed * 9.0))
		_show_batter()
	if turning != _whirr.playing:
		if turning:
			_whirr.play()
		else:
			_whirr.stop()
	var step := 0 if mixed < 0.35 else 1 if mixed < 0.75 else 2 if mixed < 1.45 else 3
	if step != _told and station_.in_use():
		_told = step
		station_.say_hint(["[Space]  Turn the beater. Flour and lumps, so far", "Coming together      [Space]  Keep turning", "A few lumps left. That’s right. Stop there      [Esc]  Step away", "Smooth as paint, and it will be as tough      [Esc]  Step away"][step])
	if not station_.in_use():
		_whirr.stop()
		_beater.position = BOWL + Vector3(0.02, 0.02, 0)
		set_process(false)
		_refresh()


func _show_batter() -> void:
	var full := went_in.size() * 0.25
	if went_in.size() == GOES.size():
		full = 0.35 + 0.65 * ladles / LADLES
	_batter.visible = not went_in.is_empty()
	_batter.position = BOWL + Vector3.UP * (0.018 + 0.066 * full)
	var wide := lerpf(0.07, 0.121, full)
	_batter.scale = Vector3(wide, 1, wide)
	var raw := Color("fbf7ec") if "flour" in went_in else Color("f4ecd4")
	_batter.material_override = Blocks.material(LullKitchenFood.paint(raw.lerp(Color("eed9a0"), snappedf(clampf(mixed * 1.2, 0.0, 1.0), 0.1)), 0.35 if mixed > 0.3 else 0.8))
	_bits.position = _batter.position
	_bits.visible = _batter.visible
	for piece: Node in _bits.get_children():
		(piece as Node3D).scale = Vector3.ONE * clampf(1.25 - mixed * 0.65, 0.05, 1.0)
		(piece as Node3D).visible = mixed < 1.7


func _show_bits() -> void:
	for old: Node in _bits.get_children():
		old.free()
	if "eggs" in went_in and mixed < 0.3:
		for x: float in [-0.03, 0.035]:
			PenthouseLarder.show_mesh(PenthouseLarder.cached("egg_yolk", func() -> Mesh: return PenthouseLarder.orb(Vector3(0.034, 0.022, 0.034), "#ffffff", 18)), Vector3(x, 0.003, 0.03), _bits).material_override = Blocks.material("#f0a010 r0.12")
	if "butter" in went_in and mixed < 0.3:
		PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_butter_pool", func() -> Mesh: return PenthouseLarder.orb(Vector3(0.09, 0.006, 0.07), "#eebc48 r0.08", 16)), Vector3(-0.02, 0.002, -0.045), _bits)
	if "flour" in went_in:
		for i: int in 14:
			PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_flour_lump", func() -> Mesh: return PenthouseLarder.orb(Vector3(0.02, 0.012, 0.018), "#fbf3dc r0.8", 8)), Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.026 * sqrt(i), _bits)


# --- Chicken


func _add_tray() -> void:
	part(PenthouseLarder.cached("lull_flour_tray", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.42, 0.008, 0.29), 0.003, "#e9e0c8 r0.25"), Vector3(0, 0.004, 0)],
		[PenthouseLarder.bent([Vector3(-0.21, 0.018, -0.145), Vector3(0.21, 0.018, -0.145), Vector3(0.21, 0.018, 0.145), Vector3(-0.21, 0.018, 0.145), Vector3(-0.21, 0.018, -0.145)], 0.009, "#1c2a5a r0.3", 8), Vector3.ZERO]])), TRAY)
	LullKitchenFood.lump(self, "flour_bed", [[Vector3.ZERO, Vector3(0.38, 0.024, 0.255)]], TRAY + Vector3.UP * 0.011, Color("fdf6e8"), 0.95)
	_tray_handle = handle("", Vector3(0.42, 0.08, 0.29), TRAY + Vector3.UP * 0.04, _dredge)


## A piece of chicken as it comes from the icebox.
static func raw_held(kind: String, coat := 0.0) -> Held:
	var held := Held.new(&"lull_raw_chicken", "", Vector3(0.13, 0.05, 0.1))
	held.data = {"kind": kind, "coat": coat}
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.13, -0.22, -0.42))
	show_raw(held)
	return held


static func show_raw(held: Held) -> void:
	for old: Node in held.get_children():
		old.free()
	var coat := float(held.data.coat)
	LullKitchenFood.chicken(held, held.data.kind, 0.0, coat)
	held.title = "Chicken, %s meat%s" % [held.data.kind, ", floured" if coat > 0.9 else ", half floured" if coat > 0.4 else ""]
	Blocks.light_from_probes(held)


func _dredge(player: Player) -> void:
	var held := Hands.of(player).item
	if held == null or held.id != &"lull_raw_chicken":
		Captions.say(self, "Flour, black pepper, red pepper, salt. Chicken is in the icebox, in buttermilk.")
		return
	if float(held.data.coat) > 0.9:
		Captions.say(self, "Both sides. Shake it, and into the fat.")
		return
	sound("jazz_kitchen_pat", TRAY, -8.0, randf_range(0.95, 1.05))
	held.data["coat"] = float(held.data.coat) + 0.5
	show_raw(held)
	Hands.of(player).describe()
	Captions.say(self, "Now the other side." if held.data.coat < 0.9 else "Pat it on. It should look like snow with opinions.")
	var puff := LullKitchenRange.wisp(self, TRAY + Vector3.UP * 0.03, 0.08, 14, Color(1, 0.98, 0.93))
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.lifetime = 1.2
	puff.preprocess = 0.0
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


# --- The board


func _add_board() -> void:
	part(PenthouseLarder.cached("lull_board", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.44, 0.026, 0.3), 0.006, "#b98a56 r0.75"), Vector3(0, 0.013, 0)],
		[Blocks.box_mesh(Vector3(0.44, 0.0265, 0.002), "#8a6238 r0.8"), Vector3(0, 0.0135, 0.05)], [Blocks.box_mesh(Vector3(0.44, 0.0265, 0.002), "#8a6238 r0.8"), Vector3(0, 0.0135, -0.06)]])), BOARD)
	_knife = pivot(BOARD + Vector3(0.15, 0.03, 0.02))
	part(PenthouseLarder.cached("lull_knife", func() -> Mesh:
		var blade := Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0.006), Vector2(0.2, 0.034), Vector2(0.17, 0.038), Vector2(0, 0.04)]), 0.0025, Blocks.material("#c4c4be r0.28 m0.9"))
		return PenthouseLarder.gather([[blade, Vector3(-0.2, -0.004, 0)], [PenthouseLarder.slab(Vector3(0.115, 0.026, 0.017), 0.006, "#2a1a12 r0.45"), Vector3(0.056, 0.024, 0)],
			[PenthouseLarder.disc(0.003, 0.0185, "#b8924e r0.3 m0.9"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0.03, 0.024, 0))], [PenthouseLarder.disc(0.003, 0.0185, "#b8924e r0.3 m0.9"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0.08, 0.024, 0))]])), Vector3.ZERO, _knife)
	_board_handle = handle("", Vector3(0.44, 0.12, 0.3), BOARD + Vector3.UP * 0.06, _use_board)
	part(PenthouseLarder.cached("lull_veg", _vegetables), Vector3(-0.76, TOP, -0.31))
	for what: String in VEGETABLES:
		handle("Put %s on the board" % {"onion": "an onion", "potato": "a potato", "tomato": "a tomato"}[what], Vector3(0.18, 0.16, 0.2), VEGETABLES[what] + Vector3.UP * 0.08, func(_player: Player) -> void:
			if chops > 0:
				Captions.say(self, "Finish what’s there first.")
			elif on_board.size() >= 3 or what in on_board:
				Captions.say(self, "That’s plenty of %s." % what if what in on_board else "The board is full.")
			else:
				on_board.append(what)
				sound("jazz_kitchen_chop", BOARD, -20.0, 0.7)
				_show_board())


static func _vegetables() -> Mesh:
	var parts: Array = [[PenthouseLarder.slab(Vector3(0.64, 0.05, 0.2), 0.008, "#8a6a42 r0.85"), Vector3(0, 0.025, 0)]]
	for x: float in [-0.1, 0.1]:
		parts.append([PenthouseLarder.slab(Vector3(0.012, 0.07, 0.2), 0.003, "#6e5030 r0.85"), Vector3(x, 0.035, 0)])
	var onion := PenthouseLarder.turned([Vector2(0, 0), Vector2(0.02, 0.003), Vector2(0.036, 0.02), Vector2(0.038, 0.034), Vector2(0.028, 0.054), Vector2(0.009, 0.066), Vector2(0.004, 0.08), Vector2(0, 0.082)], "#c98a3c r0.4", 11)
	for i: int in 5:
		parts.append([onion, PenthouseLarder.tilted(Vector3(0.5 * sin(i * 2.0), i, 0.5 * cos(i * 3.1)), Vector3(-0.27 + (i % 3) * 0.07, 0.04 + 0.04 * (i / 3), -0.05 + 0.08 * (i % 2)))])
	for i: int in 6:
		parts.append([PenthouseLarder.orb(Vector3(0.095, 0.062, 0.066), "#a8834e r0.85" if i % 2 else "#98733f r0.85", 10), PenthouseLarder.tilted(Vector3(0, i * 1.3, 0.2), Vector3(-0.045 + (i % 3) * 0.045, 0.062 + 0.036 * (i / 3), -0.05 + 0.09 * (i % 2)))])
	for i: int in 5:
		var at := Vector3(0.15 + (i % 3) * 0.062, 0.076 + 0.045 * (i / 3), -0.045 + 0.085 * (i % 2))
		parts.append([PenthouseLarder.orb(Vector3(0.066, 0.056, 0.066), "#c8301c r0.2", 11), at])
		parts.append([PenthouseLarder.orb(Vector3(0.024, 0.006, 0.02), "#4e7a30 r0.6", 6), at + Vector3.UP * 0.027])
	return PenthouseLarder.gather(parts)


func _use_board(player: Player) -> void:
	if on_board.is_empty():
		Captions.say(self, "Clean, and dished in the middle from twenty years of onions.")
	elif chops < 6:
		if _busy:
			return
		_busy = true
		chops += 1
		var at := Vector3(-0.09 + chops * 0.035, 0.03, 0.0) + BOARD
		var cut := create_tween()
		cut.tween_property(_knife, "position", at + Vector3(0.05, 0.05, 0.0), 0.08)
		cut.parallel().tween_property(_knife, "rotation", Vector3(0, 1.2, 0.18), 0.08)
		cut.tween_property(_knife, "position", at + Vector3(0.05, 0.004, 0.0), 0.07)
		cut.tween_callback(func() -> void:
			sound("jazz_kitchen_chop", BOARD, -6.0, randf_range(0.93, 1.07))
			_busy = false
			_show_board()
			if chops == 6:
				if "onion" in on_board:
					Captions.say(self, "It’s only the onion."))
		if chops == 6:
			cut.tween_property(_knife, "position", BOARD + Vector3(0.15, 0.03, 0.02), 0.2)
			cut.parallel().tween_property(_knife, "rotation", Vector3(0, PI / 2.0, 0), 0.2)
	else:
		var held := Held.new(&"lull_chopped", "Chopped " + " and ".join(PackedStringArray(on_board)), Vector3(0.12, 0.05, 0.12))
		held.data = {"things": on_board.duplicate()}
		held.pose = Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.12, -0.24, -0.44))
		PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_scoop", func() -> Mesh: return PenthouseLarder.turned([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.062, 0.022), Vector2(0.064, 0.026), Vector2(0.03, 0.005), Vector2(0, 0.004)], "#e9e0c8 r0.2", 24)), Vector3.ZERO, held)
		LullKitchenFood.hash_heap(held, 0.0, on_board, Vector3(0, 0.008, 0), 0.046)
		Hands.of(player).take(held)
		on_board.clear()
		chops = 0
		sound("jazz_kitchen_scrub", BOARD, -18.0, 1.4)
		_show_board()


func _show_board() -> void:
	if _chopped != null:
		_chopped.free()
	_chopped = pivot(BOARD + Vector3(-0.06, 0.026, 0))
	if chops > 2:
		LullKitchenFood.hash_heap(_chopped, 0.0, on_board, Vector3.ZERO, 0.05 + 0.006 * chops)
	if chops < 6:
		for i: int in on_board.size():
			var at := Vector3(0.0, 0, (i - (on_board.size() - 1) / 2.0) * 0.085)
			match on_board[i]:
				"onion":
					PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_half_onion", func() -> Mesh: return PenthouseLarder.gather([[PenthouseLarder.orb(Vector3(0.076, 0.07, 0.072), "#e8dcc0 r0.3", 16), Vector3.UP * 0.034], [PenthouseLarder.orb(Vector3(0.02, 0.016, 0.02), "#b98a4a r0.7", 8), Vector3(0.036, 0.034, 0)]])), at, _chopped)
				"potato":
					PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_peeled", func() -> Mesh: return PenthouseLarder.orb(Vector3(0.1, 0.06, 0.066), "#ecdca4 r0.5", 16)), at + Vector3.UP * 0.03, _chopped)
				"tomato":
					PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_tomato", func() -> Mesh: return PenthouseLarder.orb(Vector3(0.07, 0.058, 0.07), "#c8301c r0.2", 16)), at + Vector3.UP * 0.029, _chopped)
		for whole: Node in _chopped.get_children():
			if whole is MeshInstance3D: # Getting shorter as the knife goes along.
				(whole as Node3D).scale.x = 1.0 - 0.13 * chops
				(whole as Node3D).position.x = -0.005 * chops
	Blocks.light_from_probes(_chopped)


# --- All of it


func _refresh() -> void:
	var held := Hands.carried(self)
	_bowl_handle.prompt = "Look in the bowl"
	if ladles > 0:
		_bowl_handle.prompt = "Take a ladle of batter" if _is_mixed() else "Beat the batter"
	station_.enabled = ladles > 0
	station_.collision_layer = Interactable.LAYER if ladles > 0 else 0 # Or it hides the butter.
	_goods["eggs"].prompt = "Take an egg" if "eggs" in went_in else "Crack in two eggs"
	_basket_handle.enabled = not has_basket
	_basket_handle.prompt = "Put the basket down" if held != null and held.id == &"lull_basket" else "Room for the basket"
	_tray_handle.prompt = "Flour the chicken" if held != null and held.id == &"lull_raw_chicken" else "Look at the flour"
	_board_handle.prompt = "Look at the board" if on_board.is_empty() else "Chop" if chops < 6 else "Scrape it up"


func _show() -> void:
	_basket.visible = has_basket
	for goods: Interactable in _goods.values():
		goods.enabled = has_basket
		goods.collision_layer = Interactable.LAYER if has_basket else 0
	_basket_handle.collision_layer = 0 if has_basket else Interactable.LAYER
	_show_bits()
	_show_batter()
	_show_board()
	_refresh()


func capture() -> Variant:
	return {"in": went_in.duplicate(), "mixed": mixed, "ladles": ladles, "basket": has_basket, "board": on_board.duplicate(), "chops": chops}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	went_in.assign(was.get("in", []) as Array)
	mixed = float(was.get("mixed", 0.0))
	ladles = int(was.get("ladles", 0))
	has_basket = bool(was.get("basket", false))
	on_board.assign(was.get("board", []) as Array)
	chops = int(was.get("chops", 0))
	_show()
