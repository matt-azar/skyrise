extends Prop
## An office brewer: coffee in the basket, water in the top, switch on, wait.
## The decaf stays where it is, under its orange rim, and nobody drinks it.

const HEAD := Vector3(-0.1, 0.262, 0.045) # Middle of the basket.
const BREW := Vector3(-0.1, 0.066, 0.045)
const WARM := Vector3(0.115, 0.066, 0.045)
const JUG := Vector3(0.33, 0, 0.04)
const CAN := Vector3(-0.335, 0, 0.0)
const SECONDS := 13.0

var level := 0.72
var decaf := 0.55
var water := false
var grounds := false # Fresh coffee is in the basket.
var weak := false
var brewing := 0.0
var touched := false

var _pots: Array[Node3D] = []
var _coffee: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _basket: Node3D
var _heap: MeshInstance3D
var _jug: Node3D
var _drip: MeshInstance3D
var _light: MeshInstance3D
var _rocker: MeshInstance3D
var _steam: MeshInstance3D
var _pot_steam: MeshInstance3D
var _noise: AudioStreamPlayer3D
var _busy := false
var _switch_handle: Interactable
var _basket_handle: Interactable
var _jug_handle: Interactable


func _ready() -> void:
	remember()
	_pots = [_make_pot(BREW, "#1c1a18 r0.4"), _make_pot(WARM, "#e06a1c r0.45")]
	for i: int in 2:
		_handles.append(handle("", Vector3(0.18, 0.17, 0.2), (BREW if i == 0 else WARM) + Vector3(0, 0.085, 0.03), _pour.bind(i)))
	_basket = pivot(HEAD)
	var hopper := Shapes.lathe(PackedVector2Array([Vector2(0.006, -0.03), Vector2(0.03, -0.028), Vector2(0.062, 0.026), Vector2(0.066, 0.03), Vector2(0.061, 0.03), Vector2(0.03, -0.022)]), Blocks.material("#1f1c1a r0.4"))
	part(Office80Breaks.join([[hopper, Transform3D.IDENTITY], [Blocks.rounded_mesh(Vector3(0.026, 0.018, 0.075), 0.007, "#1f1c1a r0.4"), Office80Breaks.at(0, 0.016, 0.1)],
		[Shapes.lathe(PackedVector2Array([Vector2(0.03, -0.02), Vector2(0.058, 0.028)]), Blocks.material("#f2eee2 r0.9")), Office80Breaks.at(0, 0.004, 0)]]), Vector3.ZERO, _basket)
	_heap = part(Shapes.lathe(PackedVector2Array([Vector2(0.052, 0), Vector2(0.03, 0.007), Vector2(0, 0.009)]), Blocks.material("#2c170c r1.0")), Vector3(0, 0.014, 0), _basket)
	_basket_handle = handle("Put in fresh coffee", Vector3(0.17, 0.07, 0.17), HEAD + Vector3(0, 0, 0.055), _fill_basket)
	_jug = pivot(JUG)
	var jug := Shapes.lathe(PackedVector2Array([Vector2(0, 0.001), Vector2(0.052, 0.001), Vector2(0.058, 0.17), Vector2(0.06, 0.172)]), Blocks.material("#d8c890 r0.2 a0.45"))
	part(Office80Breaks.join([[jug, Transform3D.IDENTITY], [Blocks.cylinder_mesh(Vector3(0.104, 0.12, 0.104), "#a8c8d0 r0.05 a0.4"), Office80Breaks.at(0, 0.064, 0)],
		[Shapes.tube(Office80Breaks.curve([Vector3(0.055, 0.15, 0), Vector3(0.095, 0.145, 0), Vector3(0.1, 0.09, 0), Vector3(0.053, 0.04, 0)]), 0.008, Blocks.material("#c79a34 r0.4")), Transform3D.IDENTITY]]), Vector3.ZERO, _jug)
	_jug_handle = handle("Pour in water", Vector3(0.18, 0.2, 0.14), JUG + Vector3(0.01, 0.1, 0), _pour_water)
	_drip = cylinder(0.0022, 1.0, Vector3.ZERO, "#2a140a r0.1")
	_drip.hide()
	_light = part(Blocks.box_mesh(Vector3(0.016, 0.01, 0.004), "#401008 r0.3"), Vector3(-0.155, 0.345, 0.1395))
	_rocker = part(Blocks.rounded_mesh(Vector3(0.03, 0.02, 0.012), 0.003, "#1a1816 r0.4"), Vector3(-0.05, 0.345, 0.14))
	_switch_handle = handle("Switch on", Vector3(0.16, 0.06, 0.05), Vector3(-0.08, 0.35, 0.155), _switch)
	_noise = loop("loop_office80_brew", HEAD, -9.0, 12.0)
	_steam = Office80Breaks.steam(self, Vector3(HEAD.x, 0.462, -0.03), Vector2(0.15, 0.32))
	_pot_steam = Office80Breaks.steam(self, BREW + Vector3(0, 0.12, 0.075), Vector2(0.09, 0.17))
	Office80Breaks.steam_level(_steam, 0.0)
	_show()


func capture() -> Variant:
	if brewing > 0.0: # It finishes while nobody is looking.
		_done()
	return {"level": level, "decaf": decaf, "water": water, "grounds": grounds, "weak": weak, "touched": touched}


func restore(state: Variant) -> void:
	for key: String in state:
		set(key, state[key])
	_show()


func _make_pot(at: Vector3, rim: String) -> Node3D:
	var pot := pivot(at)
	pot.rotation.y = -PI / 2.0 + (0.25 if at.x < 0.0 else -0.2) # Handles toward the room.
	var glass := part(Shapes.lathe(PackedVector2Array([Vector2(0.052, 0.0), Vector2(0.07, 0.012), Vector2(0.073, 0.05), Vector2(0.062, 0.095), Vector2(0.046, 0.118), Vector2(0.05, 0.142)]), Blocks.material("#e4eeee r0.03 a0.22")), Vector3.ZERO, pot)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fittings: Array = [
		[Shapes.lathe(PackedVector2Array([Vector2(0.0475, 0.112), Vector2(0.0505, 0.116), Vector2(0.0525, 0.14), Vector2(0.054, 0.148), Vector2(0.05, 0.15), Vector2(0.046, 0.14), Vector2(0.0455, 0.114)]), Blocks.material(rim)), Transform3D.IDENTITY],
		[Shapes.tube(Office80Breaks.curve([Vector3(0.05, 0.14, 0), Vector3(0.095, 0.142, 0), Vector3(0.108, 0.12, 0), Vector3(0.103, 0.06, 0), Vector3(0.09, 0.03, 0)]), 0.0095, Blocks.material(rim)), Transform3D.IDENTITY],
		[Blocks.rounded_mesh(Vector3(0.03, 0.012, 0.03), 0.004, rim), Office80Breaks.at(-0.055, 0.142, 0, Vector3(0, 0, -0.35))]]
	part(Office80Breaks.join(fittings), Vector3.ZERO, pot)
	_coffee.append(part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.002), Vector2(0.05, 0.002), Vector2(0.068, 0.013), Vector2(0.071, 0.05), Vector2(0, 0.05)]), Blocks.material("#2a140a r0.08")), Vector3.ZERO, pot))
	return pot


func _show() -> void:
	for i: int in 2:
		var full := level if i == 0 else decaf
		_coffee[i].visible = full > 0.02
		_coffee[i].scale.y = maxf(full, 0.05) * 1.9
		var narrow := lerpf(1.0, 0.86, clampf((full - 0.5) * 2.0, 0.0, 1.0))
		_coffee[i].scale.x = narrow
		_coffee[i].scale.z = narrow
	(_heap.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#4a2a16 r1.0" if grounds else "#150b06 r0.5"))
	Office80Breaks.steam_level(_pot_steam, 0.8 if level > 0.05 else 0.0)
	_light.mesh = Blocks.box_mesh(Vector3(0.016, 0.01, 0.004), "#ff3818 g2.5" if brewing > 0.0 else "#401008 r0.3")
	_rocker.rotation.x = 0.25 if brewing > 0.0 else -0.25
	_switch_handle.prompt = "Brewing" if brewing > 0.0 else "Switch on"
	_basket_handle.prompt = "Put in fresh coffee" if not grounds else "Look in the basket"
	_jug_handle.prompt = "Pour in water" if not water else "The tank is full"


func _process(delta: float) -> void:
	var cup := Hands.carried(self) as Office80Cup
	for i: int in 2:
		var name_ := "coffee" if i == 0 else "decaf"
		_handles[i].prompt = "Touch the %s pot" % name_ if cup == null or cup.level > 0.8 else "Pour " + name_
	if brewing <= 0.0:
		return
	brewing -= delta
	level = minf(level + delta / SECONDS * 0.9, 1.0)
	var top := BREW.y + 0.01 + level * 0.09
	var from := HEAD.y - 0.03
	_drip.visible = brewing > 0.6 and fmod(brewing, 0.23) < 0.19
	_drip.position = Vector3(BREW.x, (top + from) / 2.0, BREW.z)
	_drip.scale = Vector3(1, maxf(from - top, 0.01), 1)
	if Engine.get_process_frames() % 6 == 0:
		_show()
	Office80Breaks.steam_level(_steam, clampf((SECONDS - brewing) / 2.0, 0.0, 1.0) * clampf(brewing, 0.0, 1.0))
	if brewing <= 0.0:
		_done()


func _done() -> void:
	brewing = 0.0
	water = false
	grounds = false
	level = 1.0
	_drip.hide()
	_noise.stop()
	Office80Breaks.steam_level(_steam, 0.0)
	_show()
	if is_inside_tree():
		sound("office80_button", HEAD, -10.0, 0.8)


func _switch(_player: Player) -> void:
	sound("office80_button", HEAD, -8.0)
	if brewing > 0.0 or _busy:
		return
	if not water:
		_rocker.rotation.x = 0.25
		create_tween().tween_property(_rocker, "rotation:x", -0.25, 0.3).set_delay(0.4)
		Captions.say(self, "It coughs. The tank is empty.")
		return
	if level > 0.35:
		_pour_out()
		return
	weak = not grounds
	if weak:
		Captions.say(self, "Same grounds as last time. Brave.")
	brewing = SECONDS
	_noise.play()
	fact("office80_coffee")
	_show()


## Old coffee goes out before new coffee comes in.
func _pour_out() -> void:
	Captions.say(self, "There is still a pot. You tip it down the drain tray first.")
	_busy = true
	sound("office80_pour", BREW, -8.0)
	var empty := create_tween()
	empty.tween_method(func(left: float) -> void:
		level = left
		_show(), level, 0.0, 1.6)
	await empty.finished
	_busy = false
	_switch(null)


func _fill_basket(_player: Player) -> void:
	if _busy:
		return
	if grounds:
		Captions.say(self, "Ground this morning. Which morning, it does not say.")
		return
	if brewing > 0.0:
		return
	_busy = true
	sound("office80_ratchet_tick", HEAD, -10.0, 0.6)
	var slide := create_tween().set_trans(Tween.TRANS_SINE)
	slide.tween_property(_basket, "position", HEAD + Vector3(0, -0.012, 0.13), 0.35)
	slide.tween_callback(func() -> void:
		_heap.hide()
		sound("office80_scoop", HEAD, -7.0))
	slide.tween_interval(0.65)
	slide.tween_callback(func() -> void:
		grounds = true
		_heap.show()
		_show())
	slide.tween_interval(0.35)
	slide.tween_property(_basket, "position", HEAD, 0.3)
	await slide.finished
	sound("office80_button", HEAD, -12.0, 0.7)
	_busy = false


func _pour_water(_player: Player) -> void:
	if _busy or brewing > 0.0:
		return
	if water:
		Captions.say(self, "Full. Switch it on.")
		return
	_busy = true
	var over := Vector3(0.055, 0.45, -0.04)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_jug, "position", over, 0.45)
	move.tween_property(_jug, "rotation:z", 1.35, 0.35)
	move.tween_callback(func() -> void: sound("office80_pour", over, -6.0))
	move.tween_interval(1.5)
	move.tween_property(_jug, "rotation:z", 0.0, 0.3)
	move.tween_property(_jug, "position", JUG, 0.45)
	await move.finished
	sound("office80_ceramic", JUG, -18.0, 0.6)
	water = true
	_busy = false
	_show()


func _pour(player: Player, which: int) -> void:
	var cup := Hands.of(player).item as Office80Cup
	if cup == null or cup.level > 0.8:
		if not touched or cup == null:
			Captions.say(self, "Still warm." if which == 0 else "Warm. Full. Untouched since they bought it.")
		touched = true
		return
	var full := level if which == 0 else decaf
	if full < 0.1:
		Captions.say(self, "Empty. Whoever empties the pot makes the next one.")
		return
	if _busy or brewing > 0.0:
		return
	_busy = true
	touched = true
	player.frozen = true
	var pot := _pots[which]
	var home := pot.transform
	var eye := global_transform.affine_inverse() * player.camera.global_transform
	var mug := eye * cup.pose.origin
	var level_eye := Basis(Vector3.UP, eye.basis.get_euler().y)
	var ready := Transform3D(level_eye, mug + level_eye * Vector3(0.12, 0.13, 0))
	var tipped := Transform3D(level_eye * Basis(Vector3.BACK, 1.0), mug + level_eye * Vector3(0.155, 0.135, 0))
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_method(func(t: float) -> void: pot.transform = home.interpolate_with(ready, t), 0.0, 1.0, 0.45)
	move.tween_method(func(t: float) -> void: pot.transform = ready.interpolate_with(tipped, t), 0.0, 1.0, 0.3)
	await move.finished
	sound("office80_pour", mug, -7.0)
	_drip.show()
	_drip.position = mug + Vector3(0, 0.1, 0)
	_drip.scale = Vector3(1.6, 0.13, 1.6)
	var drink := ("weak" if weak else "coffee") if which == 0 else "decaf"
	var rise := create_tween()
	rise.tween_method(func(t: float) -> void:
		cup.fill(drink, t)
		if which == 0:
			level = full - 0.14 * t
		else:
			decaf = full - 0.14 * t
		_show(), 0.05, 1.0, 1.3)
	await rise.finished
	_drip.hide()
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_method(func(t: float) -> void: pot.transform = tipped.interpolate_with(ready, t), 0.0, 1.0, 0.25)
	back.tween_method(func(t: float) -> void: pot.transform = ready.interpolate_with(home, t), 0.0, 1.0, 0.45)
	await back.finished
	player.frozen = false
	sound("office80_ceramic", BREW, -14.0, 0.8)
	_busy = false
