extends Prop
## The fire in the public room. It smokes, and it wants feeding. It burns low by itself
## but never out: it was lit before anyone here was born.

const FIRE := Vector3(0, 0.12, -0.36)
const LASTS := 420.0 # Seconds from a fresh log to embers.

var fuel := 0.6

var _flames: Array[ShaderMaterial] = []
var _fire: Node3D
var _glow: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _embers: StandardMaterial3D
var _logs: Array[MeshInstance3D] = []
var _smoke: CPUParticles3D
var _clock := 0.0
var _check := 0.0
var _is_near := false
var _warmed := 0


func _ready() -> void:
	remember()
	_embers = StandardMaterial3D.new()
	_embers.albedo_color = Color("2c1b12")
	_embers.roughness = 0.95
	_embers.emission_enabled = true
	_embers.emission = Color(1.0, 0.3, 0.06)
	for at: Array in [[Vector3(-0.08, 0.02, -0.08), 0.1, 1.5], [Vector3(0.1, 0.02, 0.06), -0.15, 1.45], [Vector3(0.0, 0.15, -0.01), 0.35, 1.2], [Vector3(-0.05, 0.26, 0.0), -0.4, 1.1]]:
		var piece := MobyInnParts.add(self, "log", FIRE + (at[0] as Vector3))
		piece.rotation.y = at[1]
		piece.scale = Vector3.ONE * float(at[2])
		piece.material_override = _embers
		_logs.append(piece)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.5, 0.42, -0.02), Vector3(side * 0.5, 0.06, -0.04), Vector3(side * 0.5, 0.09, -0.6)], 0.018, MobyInnParts.IRON)
		ball(0.035, Vector3(side * 0.5, 0.45, -0.02), MobyInnParts.IRON)
	box(Vector3(1.5, 0.03, 0.6), Vector3(0, 0.065, -0.36), "#3a332e r1") # Ash
	for spare: Array in [[Vector3(1.40, 0.18, 0.30), 1.5, 1.35], [Vector3(1.47, 0.24, 0.34), 1.2, -0.3], [Vector3(1.38, 0.30, 0.27), 1.4, 0.7]]:
		var log_ := MobyInnParts.add(self, "log", spare[0])
		log_.rotation = Vector3(0, spare[2], spare[1])
	_fire = pivot(FIRE + Vector3(0, 0.06, 0))
	_flames = HotelFlames.lay(_fire, Vector3.ZERO, Vector2(1.15, 0.85))
	_glow = lamp(Vector3(0, 0.75, 0.55), Color(1.0, 0.55, 0.24), 1.4, 6.0)
	_crackle = loop("loop_hotel_fire", FIRE, -5.0, 14.0)
	_smoke = CPUParticles3D.new()
	_smoke.position = Vector3(0, 1.22, 0.05)
	_smoke.amount = 10
	_smoke.lifetime = 5.0
	_smoke.preprocess = 4.0
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_smoke.emission_box_extents = Vector3(0.7, 0.02, 0.05)
	_smoke.direction = Vector3(0, 1, 0.35)
	_smoke.spread = 12.0
	_smoke.gravity = Vector3.ZERO
	_smoke.initial_velocity_min = 0.12
	_smoke.initial_velocity_max = 0.24
	_smoke.scale_amount_min = 0.5
	_smoke.scale_amount_max = 1.0
	_smoke.mesh = MobyInnParts.puff()
	_smoke.color_ramp = MobyInnParts.fading(0.06)
	add_child(_smoke)
	handle("Feed the fire", Vector3(1.7, 1.0, 0.12), Vector3(0, 0.6, 0.10), _on_fire)
	handle("Take a log", Vector3(0.5, 0.45, 0.5), Vector3(1.42, 0.24, 0.30), _on_basket)
	handle("Warm your hands", Vector3(1.7, 0.25, 0.3), Vector3(0, 1.28, 0.22), func(_player: Player) -> void:
		_warmed += 1
		Captions.say(self, ["Your fingers come back one at a time.", "“To enjoy bodily warmth, some small part of you must be cold.” The window has your back.", "It smokes. Everything in this house has been a little smoked, the painting most."][_warmed % 3] as String))


func capture() -> Variant:
	return fuel


func restore(state: Variant) -> void:
	fuel = float(state)


func _on_basket(player: Player) -> void:
	if Hands.has(self, "log"):
		Hands.of(player).discard()
	else:
		var held := Held.new(&"log", "Log", Vector3(0.6, 0.14, 0.14))
		held.add_child(MobyInnParts.loose("log"))
		held.pose = Transform3D(Basis.from_euler(Vector3(0, 0.5, 0.1)), Vector3(0.2, -0.36, -0.62))
		held.mass = 2.0
		Hands.of(player).take(held)
	sound("moby_inn_log", Vector3(1.4, 0.3, 0.3), -14.0, 1.3)


func _on_fire(player: Player) -> void:
	if Hands.has(self, "log"):
		Hands.of(player).discard()
		fuel = 1.0
		sound("moby_inn_log", FIRE, -4.0)
		Captions.say(self, "It takes it.")
	elif Hands.has(self, "shavings"):
		Hands.of(player).discard()
		fuel = minf(fuel + 0.35, 1.25)
		sound("moby_inn_blaze", FIRE, -4.0)
		Captions.say(self, "All that planing, up the chimney in a breath.")
	else:
		Captions.say(self, "There are logs in the basket.")


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.4
		_is_near = MobyInnParts.player_near(self, 15.0)
		if _is_near != _crackle.playing:
			_crackle.playing = _is_near
		_smoke.emitting = _is_near
	if not _is_near:
		return
	fuel = maxf(fuel - delta / LASTS, 0.12)
	_clock += delta
	var heat := smoothstep(0.0, 1.0, fuel * 0.75 + 0.2)
	_fire.scale = Vector3(lerpf(0.7, 1.05, heat), lerpf(0.35, 1.1, heat), 1)
	var flicker := 0.87 + 0.08 * sin(_clock * 11.0) + 0.05 * sin(_clock * 17.3 + 1.0) + 0.06 * sin(_clock * 4.1)
	_glow.light_energy = lerpf(0.6, 1.9, heat) * flicker
	_embers.emission_energy_multiplier = (0.25 + 0.35 * heat) * flicker
	_logs[3].visible = fuel > 0.7
	_logs[2].visible = fuel > 0.3
	_crackle.volume_db = lerpf(-12.0, -4.0, heat)
