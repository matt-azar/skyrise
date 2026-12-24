class_name LibHallFire
extends Prop
## One of the Reading Room's two fires, to light, feed and put out.

const HEARTH := Vector3(0, 0.13, 0.22)
const NEAR := 9.0
const HIGH := 1.3
const LOW := 0.75

@export var lit := false

var heat := 0.0

var _blaze := LOW
var _flames: Array[ShaderMaterial] = []
var _sheets: Node3D
var _embers: StandardMaterial3D
var _glow: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _light_it: Interactable
var _feed_it: Interactable
var _clock := 0.0


func _ready() -> void:
	remember()
	_embers = StandardMaterial3D.new()
	_embers.albedo_color = Color("2c1f17")
	_embers.roughness = 0.95
	_embers.emission_enabled = true
	_embers.emission = Color(1.0, 0.28, 0.05)
	_embers.emission_energy_multiplier = 0.0
	for one: Array in [[Vector3(-0.03, 0.05, -0.06), Vector3(0, 0.1, PI / 2.0), 0.055, 0.66], [Vector3(0.03, 0.05, 0.07), Vector3(0, -0.12, PI / 2.0), 0.05, 0.62], [Vector3(0, 0.135, 0.0), Vector3(0.1, 0.4, PI / 2.0 + 0.1), 0.045, 0.56]]:
		var piece := cylinder(one[2], one[3], HEARTH + (one[0] as Vector3), "#3a281c r0.95")
		piece.rotation = one[1]
		piece.material_override = _embers
	_sheets = pivot(HEARTH)
	_flames = HotelFlames.lay(_sheets, Vector3(0, 0.04, 0), Vector2(0.86, 0.72))
	_glow = lamp(Vector3(0, 0.7, 0.95), Color("ff9a48"), 0.0, 4.6)
	_crackle = loop("loop_hotel_lib_fire", Vector3(0, 0.4, 0.2), -9.0, 12.0)
	_light_it = handle("", Vector3(0.98, 0.7, 0.08), Vector3(0, 0.5, 0.44), func(_player: Player) -> void: set_lit(not lit, true))
	_feed_it = handle("Put a log on the fire", Vector3(0.42, 0.5, 0.42), Vector3(-0.95, 0.3, 0.82), func(_player: Player) -> void: feed())
	set_lit(lit)
	_settle()


func set_lit(now: bool, heard := false) -> void:
	lit = now
	_light_it.prompt = "Bank the fire" if now else "Light the fire"
	if heard:
		sound("hotel_match" if now else "hotel_snuff", HEARTH, -6.0, 1.0 if now else 0.5)
	set_process(true)


func feed() -> void:
	sound("hotel_lib_log", HEARTH, -4.0, randf_range(0.94, 1.06))
	if not lit:
		Captions.say(self, "Laid. It wants a match.", 2.0)
		return
	_blaze = HIGH
	set_process(true)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
	_settle()


func _settle() -> void:
	heat = 1.0 if lit else 0.0
	_blaze = LOW


func _process(delta: float) -> void:
	_clock += delta
	heat = move_toward(heat, 1.0 if lit else 0.0, delta * 0.4)
	_blaze = move_toward(_blaze, LOW, delta * 0.012)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var away := player.global_position.distance_to(global_position) if player != null else 99.0
	var burning := heat > 0.01 and away < 30.0
	if burning and away < 14.0 != _crackle.playing:
		_crackle.playing = away < 14.0
	elif not burning and _crackle.playing:
		_crackle.stop()
	_sheets.visible = burning
	_glow.visible = burning and away < NEAR
	var flicker := 0.86 + 0.08 * sin(_clock * 9.0) + 0.06 * sin(_clock * 14.3 + 1.0) + 0.05 * sin(_clock * 23.0)
	_embers.emission_energy_multiplier = heat * 0.5 * flicker
	_glow.light_energy = 1.5 * heat * _blaze * flicker
	if heat <= 0.01 and not lit:
		set_process(false)
	for look: ShaderMaterial in _flames:
		look.set_shader_parameter(&"strength", _blaze * heat)
