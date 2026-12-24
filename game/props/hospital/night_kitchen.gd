class_name HospitalNightKitchen
extends HospitalNightDoors
## The night kitchen's counter: a percolator, a soup pot, milk and eggs on the hot
## plate, a toaster, jars to stir up, clean cups, and a sink that takes dirty ones.
## Its still parts, and where things stand, are in tools/floors/hospital_night.py.

const TOP := 0.9
const PERCOLATOR := Vector3(0.45, 0.955, -0.1)
const SOUP := Vector3(0.82, 0.955, -0.06)
const MILK := Vector3(1.13, 0.955, 0.1)
const EGG := Vector3(0.46, 0.955, 0.15)
const TOASTER := Vector3(-0.08, 0.9, 0.0)
const CUPS := Vector3(-0.42, 0.9, 0.0)
const SINK := Vector3(-0.9, 0.9, 0.03)
const HIGHEST := 6
const PERK_SECONDS := 9.0
const TOAST_SECONDS := 5.0
const EGG_SECONDS := 7.0

## Cups left in the percolator.
var coffee := 4
var is_perking := false
var is_toasting := false
var toast_ready := false
var egg_ready := false

var _pour: Interactable
var _brew: Interactable
var _knob: MeshInstance3D
var _perk: AudioStreamPlayer3D
var _coffee_steam: CPUParticles3D
var _ladle: Node3D
var _lid: Node3D
var _slices: Node3D
var _lever: Node3D
var _toast: Interactable
var _glow: MeshInstance3D
var _toaster_hum: AudioStreamPlayer3D
var _egg: Interactable
var _egg_pan: Node3D
var _glass: Node3D
var _is_boiling := false


func _ready() -> void:
	super()
	_make_percolator()
	await FloorManager.breathe(self)
	_make_pots()
	_make_toaster()
	await FloorManager.breathe(self)
	handle("Take a cup", Vector3(0.2, 0.34, 0.2), CUPS + Vector3(0, 0.17, 0), func(player: Player) -> void:
		HospitalNightFood.serve(player, "cup")
		sound("clink", CUPS, -12.0))
	for jar: Array in [["Stir up some beef tea", "beef_tea", 0.28], ["Stir up honey and lemon", "honey_lemon", 0.62]]:
		handle(jar[0], Vector3(0.24, 0.24, 0.18), Vector3(jar[2], 1.55, -0.18), func(player: Player) -> void:
			sound("hotel_pour", SOUP, -10.0, 1.15)
			HospitalNightFood.serve(player, jar[1]))
	var wash := handle("Wash up", Vector3(0.5, 0.1, 0.36), SINK + Vector3(0, -0.05, 0.02), _wash)
	wash.name = "Wash"


func capture() -> Variant:
	return {"open": open, "coffee": coffee}


func restore(state: Variant) -> void:
	super(state)
	coffee = clampi(int((state as Dictionary).get("coffee", coffee)) if state is Dictionary else coffee, 0, HIGHEST)
	_show_coffee()


# --- Coffee


func _make_percolator() -> void:
	_knob = part(Shapes.sphere(Vector3(0.042, 0.05, 0.042), Blocks.material("#6a3a18 r0.05 a0.75"), 14), PERCOLATOR + Vector3(0, 0.292, 0))
	_perk = loop("loop_hospital_night_percolator", PERCOLATOR, -8.0, 12.0)
	_coffee_steam = HospitalNight.steam(self, PERCOLATOR + Vector3(0.09, 0.24, 0))
	_pour = handle("Pour a cup of coffee", Vector3(0.26, 0.2, 0.2), PERCOLATOR + Vector3(0, 0.12, 0), func(player: Player) -> void:
		coffee -= 1
		sound("hotel_pour", PERCOLATOR, -8.0)
		HospitalNightFood.serve(player, "coffee")
		_show_coffee())
	_brew = handle("Make fresh coffee", Vector3(0.18, 0.13, 0.18), PERCOLATOR + Vector3(0, 0.29, 0), func(_player: Player) -> void: _start_coffee())
	_show_coffee()


func _start_coffee() -> void:
	is_perking = true
	_show_coffee()
	sound("hospital_night_key", PERCOLATOR, -10.0)
	Captions.say(self, "Water, coffee, and patience.", 2.0)
	_perk.play()
	_coffee_steam.emitting = true
	var bubbling := create_tween().set_loops(int(PERK_SECONDS / 0.5))
	bubbling.tween_property(_knob, "scale", Vector3(1.0, 1.12, 1.0), 0.12)
	bubbling.tween_property(_knob, "scale", Vector3.ONE, 0.38)
	await get_tree().create_timer(PERK_SECONDS, false).timeout
	if not is_inside_tree():
		return
	is_perking = false
	coffee = HIGHEST
	_perk.stop()
	_coffee_steam.emitting = false
	_show_coffee()
	fact("hospital_night_percolator")
	HospitalNight.tell(self, &"coffee")


func _show_coffee() -> void:
	HospitalNight.allow(_pour, coffee > 0 and not is_perking)
	HospitalNight.allow(_brew, not is_perking)


# --- Soup, milk and eggs


func _make_pots() -> void:
	_lid = pivot(SOUP + Vector3(0.1, 0.2, 0))
	lathe([Vector2(0.128, 0), Vector2(0.13, 0.006), Vector2(0.06, 0.026), Vector2(0.012, 0.03), Vector2(0.01, 0.04), Vector2(0.02, 0.05), Vector2(0.016, 0.06), Vector2(0, 0.062)], Vector3(-0.1, 0, 0), "#17307f r0.22", _lid)
	_ladle = pivot(SOUP + Vector3(0.09, 0.09, 0.05))
	tube([Vector3(0, 0, 0), Vector3(0.05, 0.16, 0.01), Vector3(0.065, 0.2, 0.012), Vector3(0.055, 0.215, 0.012)], 0.004, "chrome", _ladle)
	handle("Ladle out some broth", Vector3(0.3, 0.27, 0.27), SOUP + Vector3(0, 0.13, 0), func(player: Player) -> void:
		var lift := create_tween().set_trans(Tween.TRANS_SINE)
		lift.tween_property(_lid, "rotation:z", -0.9, 0.25)
		lift.parallel().tween_property(_ladle, "position:y", SOUP.y + 0.2, 0.4)
		lift.tween_property(_ladle, "position:y", SOUP.y + 0.09, 0.3)
		lift.tween_property(_lid, "rotation:z", 0.0, 0.25)
		sound("hotel_pour", SOUP, -10.0, 0.85)
		HospitalNightFood.serve(player, "broth"))
	handle("Pour some warm milk", Vector3(0.2, 0.16, 0.3), MILK + Vector3(0, 0.07, 0.02), func(player: Player) -> void:
		sound("hotel_pour", MILK, -10.0, 1.1)
		HospitalNightFood.serve(player, "milk"))
	var simmer := loop("loop_hotel_simmer", SOUP, -24.0, 5.0)
	simmer.play.call_deferred()
	HospitalNight.steam(self, SOUP + Vector3(-0.08, 0.2, 0.06), 0.03).emitting = true
	_egg_pan = pivot(EGG)
	part(Shapes.sphere(Vector3(0.04, 0.053, 0.04), Blocks.material("#e2b890 r0.5"), 14), Vector3(0, 0.045, 0), _egg_pan).rotation.z = 1.2
	_egg = handle("Boil an egg", Vector3(0.2, 0.13, 0.17), EGG + Vector3(0, 0.06, 0.02), _on_egg)
	# A sand glass, which runs while the egg boils.
	_glass = pivot(Vector3(0.66, TOP + 0.055, 0.22))
	for side: float in [-1.0, 1.0]:
		var bulb := part(Shapes.lathe(PackedVector2Array([Vector2(0.002, 0), Vector2(0.016, 0.018), Vector2(0.017, 0.036), Vector2(0.012, 0.045)]), Blocks.material("glass"), 14), Vector3.ZERO, _glass)
		bulb.rotation.z = 0.0 if side > 0.0 else PI
		cylinder(0.021, 0.006, Vector3(0, side * 0.049, 0), "#17307f r0.3", _glass)
	lathe([Vector2(0.0, 0), Vector2(0.014, 0.018), Vector2(0.014, 0.026), Vector2(0, 0.028)], Vector3(0, -0.046, 0), "#d8b070 r0.9", _glass)


func _on_egg(player: Player) -> void:
	if _is_boiling:
		return
	if egg_ready:
		egg_ready = false
		_egg.prompt = "Boil an egg"
		HospitalNightFood.serve(player, "egg")
		sound("clink", EGG, -12.0)
		return
	_is_boiling = true
	_egg.prompt = "Wait for the sand"
	create_tween().tween_property(_glass, "rotation:z", _glass.rotation.z + PI, 0.4).set_trans(Tween.TRANS_SINE)
	sound("clink", EGG, -16.0, 0.8)
	var wobble := create_tween().set_loops(int(EGG_SECONDS / 0.4))
	wobble.tween_property(_egg_pan, "position", EGG + Vector3(0.004, 0.003, 0), 0.2)
	wobble.tween_property(_egg_pan, "position", EGG, 0.2)
	await get_tree().create_timer(EGG_SECONDS, false).timeout
	if is_inside_tree():
		_is_boiling = false
		egg_ready = true
		_egg.prompt = "Take the egg"
		sound("hospital_night_bell", EGG, -22.0, 1.5)


# --- Toast


func _make_toaster() -> void:
	_slices = pivot(TOASTER + Vector3(0, 0.06, 0))
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.105, 0.1, 0.013), 0.006, Vector3(0, 0.05, side * 0.026), "#c08a48 r0.85", _slices)
	_slices.visible = false
	_lever = pivot(TOASTER + Vector3(0.142, 0.135, 0))
	rounded(Vector3(0.022, 0.012, 0.035), 0.004, Vector3.ZERO, "#17307f r0.3", _lever)
	_glow = box(Vector3(0.11, 0.003, 0.074), TOASTER + Vector3(0, 0.158, 0), "#ff6020 g2.5")
	_glow.visible = false
	_toaster_hum = loop("loop_office80_toaster", TOASTER, -12.0, 8.0)
	_toast = handle("Make toast", Vector3(0.32, 0.24, 0.2), TOASTER + Vector3(0, 0.12, 0), _on_toast)


func _on_toast(player: Player) -> void:
	if is_toasting:
		return
	if toast_ready:
		toast_ready = false
		_slices.visible = false
		_toast.prompt = "Make toast"
		HospitalNightFood.serve(player, "toast")
		sound("clink", TOASTER, -14.0)
		return
	is_toasting = true
	_toast.prompt = "Toasting"
	_slices.visible = true
	_slices.position.y = TOASTER.y + 0.095
	sound("office80_toaster_down", TOASTER, -8.0)
	var down := create_tween().set_parallel()
	down.tween_property(_slices, "position:y", TOASTER.y + 0.045, 0.15)
	down.tween_property(_lever, "position:y", TOASTER.y + 0.06, 0.15)
	_glow.visible = true
	_toaster_hum.play()
	await get_tree().create_timer(TOAST_SECONDS, false).timeout
	if not is_inside_tree():
		return
	is_toasting = false
	toast_ready = true
	_toast.prompt = "Take the toast"
	_glow.visible = false
	_toaster_hum.stop()
	sound("hospital_night_pop", TOASTER, -4.0)
	create_tween().tween_property(_lever, "position:y", TOASTER.y + 0.135, 0.06)
	var up := create_tween()
	up.tween_property(_slices, "position:y", TOASTER.y + 0.21, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.tween_property(_slices, "position:y", TOASTER.y + 0.095, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _wash(player: Player) -> void:
	var held := HospitalNightFood.carried(self)
	if held.is_empty():
		Captions.say(self, "Clean. Somebody dried it, too.", 2.0)
		return
	Hands.of(player).discard()
	sound("ice_drop", SINK, -12.0, 0.7)
	Captions.say(self, "Washed, dried and hung up." if held == "cup" else "A pity. But a clean one.", 2.0)
