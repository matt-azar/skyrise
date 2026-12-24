class_name LullCellarFurnace
extends Prop
## The coal furnace that heats the club, with a gauge that has opinions, a bin of coal and
## a shovel. Fed, it warms up over a minute and is content for ten.

const SHOVEL := &"jazz_cellar_shovel"
const MOUTH := Vector3(0, 0.78, 0.43)
const GAUGE := Vector3(0, 1.55, 0.44)
const BIN := Vector3(-1.42, 0.0, 0.0)
const FULL := 5.0
const BURN := 110.0 # Seconds for one shovelful.

var coal := 1.2
var heat := 0.3
var is_open := false

var _door: Node3D
var _door_handle: Interactable
var _bin_handle: Interactable
var _shovel: Node3D
var _embers: StandardMaterial3D
var _flames: Node3D
var _needle: Node3D
var _roar: AudioStreamPlayer3D
var _clock: Timer


func _ready() -> void:
	remember()
	_embers = StandardMaterial3D.new()
	_embers.albedo_color = Color(0.12, 0.05, 0.03)
	_embers.emission_enabled = true
	_embers.emission = Color(1.0, 0.36, 0.1)
	_embers.emission_energy_multiplier = 1.0
	var bed := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i: int in 34:
		bed.ball(Vector3.ONE * dice.randf_range(0.05, 0.09), Vector3(dice.randf_range(-0.19, 0.19), dice.randf_range(0.0, 0.07), dice.randf_range(-0.2, -0.02)), "#ffffff", Vector3(dice.randf() * 90, 0, dice.randf() * 90), 6)
	part(bed.build(), MOUTH + Vector3(0, -0.13, -0.02)).material_override = _embers
	_flames = pivot(MOUTH + Vector3(0, -0.09, -0.1))
	var fire := BowlingAssembly.new()
	for i: int in 9:
		fire.lathe([Vector2(0, 0), Vector2(0.03, 0.03), Vector2(0.026, 0.09), Vector2(0.01, 0.17), Vector2(0, 0.22)], Vector3((i - 4) * 0.045, 0, sin(i * 2.1) * 0.05), "#ff9a3a g2.4 a0.65", Vector3(0, i * 40, sin(i * 1.7) * 9), 7)
	part(fire.build(), Vector3.ZERO, _flames).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_door = pivot(MOUTH + Vector3(-0.24, 0, 0.035))
	var iron := "#2c2b2c r0.5 m0.6"
	var leaf := BowlingAssembly.new()
	leaf.rounded(Vector3(0.48, 0.36, 0.035), 0.012, Vector3(0.24, 0, 0), iron)
	leaf.rounded(Vector3(0.36, 0.24, 0.02), 0.01, Vector3(0.24, 0, 0.018), "#38363a r0.5 m0.6")
	leaf.text("NO. 9", 0.055, Vector3(0.24, 0.045, 0.029), "#a99a78 r0.5 m0.5", "deco")
	leaf.text("ETNA", 0.05, Vector3(0.24, -0.05, 0.029), "#a99a78 r0.5 m0.5", "deco")
	leaf.tube([Vector3(0.43, 0.06, 0.015), Vector3(0.43, 0.05, 0.07), Vector3(0.43, -0.05, 0.07), Vector3(0.43, -0.06, 0.015)], 0.009, "#b8924e r0.35 m0.85")
	part(leaf.build(), Vector3.ZERO, _door)
	_door_handle = handle("", Vector3(0.52, 0.42, 0.2), MOUTH + Vector3(0, 0, 0.06), _use_mouth)
	var dial := pivot(GAUGE)
	var face := BowlingAssembly.new()
	face.cylinder(0.12, 0.05, Vector3.ZERO, "#b8924e r0.32 m0.9", Vector3(90, 0, 0), 28)
	face.cylinder(0.104, 0.053, Vector3(0, 0, 0.001), "#ece2c8 r0.6", Vector3(90, 0, 0), 28)
	part(face.build(), Vector3.ZERO, dial)
	for i: int in 5:
		var a := lerpf(2.1, -2.1, i / 4.0)
		RomeStreet.paint(words(["ASLEEP", "COOL", "FAIR", "WARM", "PROUD"][i], 0.015, Vector3(-sin(a) * 0.066, cos(a) * 0.07, 0.029), Color("2a2018"), "serif_bold", dial))
	_needle = pivot(Vector3(0, 0, 0.032), dial)
	box(Vector3(0.005, 0.07, 0.002), Vector3(0, 0.026, 0), "#8a1f16 r0.5", _needle)
	cylinder(0.01, 0.008, Vector3.ZERO, "#b8924e r0.32 m0.9", _needle).rotation.x = PI / 2.0
	handle("Read the gauge", Vector3(0.26, 0.26, 0.1), GAUGE, func(_by: Player) -> void:
		sound("jazz_cellar_tick", GAUGE, -8.0)
		Captions.say(self, "You tap the glass. %s" % ("Proud. Upstairs, somebody would be fanning herself with a menu." if heat > 0.8 else "Warm enough for bare shoulders." if heat > 0.5 else "Fair. It would not say no to some coal." if heat > 0.25 else "Asleep.")))
	_bin_handle = handle("Shovel up some coal", Vector3(0.9, 0.6, 0.8), BIN + Vector3(0, 0.42, 0.05), _use_bin)
	_shovel = pivot(BIN + Vector3(0.3, 0.52, 0.3))
	_shovel.rotation = Vector3(-0.95, 0.35, 0)
	part(_shovel_mesh(false), Vector3.ZERO, _shovel)
	_roar = loop("loop_hotel_fire", MOUTH, -14.0, 8.0)
	_clock = Timer.new()
	_clock.wait_time = 1.0
	_clock.autostart = true
	_clock.timeout.connect(_burn)
	add_child(_clock)
	FloorManager.when_complete(func() -> void:
		if is_inside_tree():
			_roar.play())
	_swing(false, true)
	_show()


func stoke() -> void:
	coal = minf(coal + 1.0, FULL)
	sound("jazz_cellar_coal", MOUTH, -4.0)
	if coal >= FULL:
		Captions.say(self, "It is full, and hums about it.")
	_show()


func _use_mouth(player: Player) -> void:
	var item := Hands.of(player).item
	if is_open and item != null and item.id == SHOVEL and bool(item.data.full):
		_load(item, false)
		stoke()
	else:
		_swing(not is_open)


func _use_bin(player: Player) -> void:
	var item := Hands.of(player).item
	sound("jazz_cellar_coal", BIN + Vector3(0, 0.4, 0), -9.0, 1.2)
	if item != null and item.id == SHOVEL:
		if bool(item.data.full):
			Hands.of(player).discard()
			_shovel.show()
			_show()
			return
		_load(item, true)
		return
	var made := Held.new(SHOVEL, "Shovel", Vector3(0.24, 0.12, 0.3))
	made.pose = Transform3D(Basis.from_euler(Vector3(0.15, 0.1, 0)), Vector3(0.16, -0.36, -0.5))
	var look := MeshInstance3D.new()
	look.name = "Look"
	made.add_child(look)
	_shovel.hide()
	_load(made, true)
	Hands.of(player).take(made)
	_show()


func _load(item: Held, full: bool) -> void:
	item.data["full"] = full
	item.title = "Shovel of coal" if full else "Coal shovel"
	(item.get_node(^"Look") as MeshInstance3D).mesh = _shovel_mesh(full)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and Hands.of(player).item == item:
		Hands.of(player).describe()
	_show.call_deferred()


## The blade is ahead (-Z) and the handle toward the player.
static func _shovel_mesh(full: bool) -> Mesh:
	var weld := BowlingAssembly.new()
	weld.box(Vector3(0.22, 0.006, 0.26), Vector3(0, 0, -0.26), "#6a6c70 r0.4 m0.8")
	for x: float in [-0.108, 0.108]:
		weld.box(Vector3(0.006, 0.045, 0.24), Vector3(x, 0.02, -0.25), "#6a6c70 r0.4 m0.8")
	weld.box(Vector3(0.22, 0.05, 0.006), Vector3(0, 0.022, -0.132), "#6a6c70 r0.4 m0.8")
	weld.tube([Vector3(0, 0.03, -0.13), Vector3(0, 0.05, 0.05), Vector3(0, 0.06, 0.42)], 0.014, "#8a6238 r0.6")
	weld.cylinder(0.014, 0.12, Vector3(0, 0.06, 0.43), "#8a6238 r0.6", Vector3(0, 0, 90), 10)
	if full:
		var dice := RandomNumberGenerator.new()
		dice.seed = 8
		for i: int in 22:
			weld.ball(Vector3.ONE * dice.randf_range(0.035, 0.06), Vector3(dice.randf_range(-0.08, 0.08), 0.025 + dice.randf() * 0.04, dice.randf_range(-0.36, -0.17)), "#17161a r0.35", Vector3(dice.randf() * 90, dice.randf() * 90, 0), 6)
	return weld.build()


func _burn() -> void:
	coal = maxf(coal - _clock.wait_time / BURN, 0.35)
	heat = move_toward(heat, clampf(coal / 4.0, 0.0, 1.0), 0.016)
	_show()


func _show() -> void:
	_embers.emission_energy_multiplier = 0.5 + heat * 2.6
	_flames.scale = Vector3(1, 0.4 + heat * 1.1, 1)
	_needle.rotation.z = lerpf(2.1, -2.1, heat)
	_roar.volume_db = lerpf(-24.0, -8.0, heat) - (0.0 if is_open else 6.0)
	var item := Hands.carried(self) if is_inside_tree() else null
	var full := item != null and item.id == SHOVEL and bool(item.data.get("full", false))
	_bin_handle.prompt = "Put the shovel back" if full else "Shovel up some coal"
	_door_handle.prompt = "Open the furnace" if not is_open else "Throw on the coal" if full else "Shut the furnace"


func _swing(now: bool, instant := false) -> void:
	is_open = now
	var turn := -1.85 if now else 0.0
	if instant:
		_door.rotation.y = turn
	else:
		sound("jazz_cellar_flap", MOUTH, -5.0, 0.8)
		create_tween().tween_property(_door, ^"rotation:y", turn, 0.5).set_trans(Tween.TRANS_SINE)
	_show()


func capture() -> Variant:
	return {"coal": coal, "heat": heat, "open": is_open}


func restore(state: Variant) -> void:
	coal = float((state as Dictionary).get("coal", coal))
	heat = float((state as Dictionary).get("heat", heat))
	_swing(bool((state as Dictionary).get("open", false)), true)
