class_name HauntedParlorFire
extends Prop
## The parlor's fireplace, to light and to put out. It burns blue while a spirit
## is in the room: during a séance, or for a moment by itself.

const GROUP := &"haunted_parlor_fire"
const HEARTH := Vector3(0, 0.16, 0.2)
const REACH := 16.0

@export var lit := true

var _flames: Node3D
var _paint: ShaderMaterial
var _glow: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _handle: Interactable
var _embers: StandardMaterial3D
var _heat := 0.0
var _cold := 0.0
var _blue_for := 0.0
var _clock := 0.0


## Turns the parlor's fire blue for some seconds.
static func turn_blue(from: Node, seconds: float) -> void:
	var fire := from.get_tree().get_first_node_in_group(GROUP) as HauntedParlorFire
	if fire != null and fire.lit:
		fire._blue_for = maxf(fire._blue_for, seconds)


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_embers = StandardMaterial3D.new()
	_embers.albedo_color = Color("241812")
	_embers.roughness = 0.95
	_embers.emission_enabled = true
	for log_at: Array in [[Vector3(-0.02, 0.05, -0.05), Vector3(0, 0.12, PI / 2.0), 0.045, 0.52], [Vector3(0.03, 0.05, 0.06), Vector3(0, -0.15, PI / 2.0), 0.04, 0.48], [Vector3(0, 0.12, 0.0), Vector3(0.1, 0.5, PI / 2.0 + 0.12), 0.036, 0.44]]:
		var piece := cylinder(log_at[2], log_at[3], HEARTH + (log_at[0] as Vector3), "#3a281c r0.95")
		piece.rotation = log_at[1]
		piece.material_override = _embers
	_flames = pivot(HEARTH + Vector3(0, 0.03, 0))
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/haunted/parlor/parlor_fire.gdshader") as Shader
	for i: int in 3:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.58 - i * 0.07, 0.5 - i * 0.05)
		sheet.material = _paint
		part(sheet, Vector3((i - 1) * 0.045, 0.22, -0.07 + i * 0.065), _flames).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow = lamp(Vector3(0, 0.6, 0.8), HauntedFlame.WARM, 0.0, 4.6)
	_crackle = loop("loop_hotel_fire", HEARTH, -9.0, 11.0)
	_handle = handle("", Vector3(0.8, 0.66, 0.1), Vector3(0, 0.42, 0.42), func(_by: Player) -> void: set_lit(not lit, true))
	HauntedHouse.behind_back(self, 47.0, Vector3(0, 0.5, 0.4), func() -> void: turn_blue(self, 14.0))
	set_lit(lit)
	_heat = 1.0 if lit else 0.0


func set_lit(now: bool, heard := false) -> void:
	lit = now
	_handle.prompt = "Put out the fire" if now else "Light the fire"
	if heard:
		sound("hotel_match" if now else "hotel_snuff", HEARTH, -6.0, 1.0 if now else 0.5)
	set_process(true)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
	_heat = 1.0 if lit else 0.0


func _process(delta: float) -> void:
	_clock += delta
	_blue_for = maxf(_blue_for - delta, 0.0)
	_heat = move_toward(_heat, 1.0 if lit else 0.0, delta * 0.5)
	_cold = move_toward(_cold, 1.0 if _blue_for > 0.0 else 0.0, delta * 0.6)
	var house := HauntedHouse.of(self)
	var near := _heat > 0.01 and (house == null or house.distance(global_position) < REACH)
	if near != _crackle.playing:
		_crackle.playing = near
	_flames.visible = near
	_glow.visible = near
	if not near:
		return
	var flicker := 0.85 + 0.09 * sin(_clock * 11.0) + 0.06 * sin(_clock * 17.3 + 1.0) + 0.06 * sin(_clock * 4.1)
	_flames.scale = Vector3(lerpf(0.7, 1.0, _heat), maxf(_heat, 0.02), 1.0)
	_paint.set_shader_parameter(&"cold", _cold)
	_glow.light_energy = 1.2 * _heat * flicker
	_glow.light_color = HauntedFlame.WARM.lerp(HauntedFlame.COLD, _cold)
	_embers.emission = Color(1.0, 0.3, 0.06).lerp(Color(0.1, 0.3, 1.0), _cold)
	_embers.emission_energy_multiplier = _heat * 0.45 * flicker
