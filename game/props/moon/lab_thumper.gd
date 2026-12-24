class_name MoonLabThumper
extends Prop
## A thirty-kilo weight on a tripod. Haul it up, let it go, and the drum in the laboratory hears
## what the ground is made of.

const LOW := 0.24
const HIGH := 2.7

var is_up := false

var _weight: Node3D
var _handle: Interactable
var _dust: CPUParticles3D
var _is_busy := false


func _ready() -> void:
	_weight = pivot(Vector3(0, LOW, 0))
	rounded(Vector3(0.34, 0.34, 0.22), 0.04, Vector3.ZERO, "#3a3e40 r0.45 m0.6", _weight)
	box(Vector3(0.345, 0.05, 0.225), Vector3(0, 0.06, 0), "#d2571e r0.5", _weight)
	words("30 KG", 0.07, Vector3(0, -0.05, 0.113), Color("e8e2d0"), "sign", _weight)
	cylinder(0.02, 0.08, Vector3(0, 0.2, 0), "#b4b9bb r0.38 m0.75", _weight)
	# The box with the button, on a post to one side.
	rounded(Vector3(0.05, 0.95, 0.05), 0.01, Vector3(0.95, 0.475, 0.7), "#b4b9bb r0.38 m0.75")
	rounded(Vector3(0.24, 0.2, 0.1), 0.02, Vector3(0.95, 1.0, 0.7), "#d2571e r0.5")
	cylinder(0.04, 0.03, Vector3(0.95, 0.99, 0.755), "#c22a1a r0.4").rotation.x = PI / 2.0
	words("THUMPER", 0.03, Vector3(0.95, 1.065, 0.752), Color("f4efe2"), "sign")
	_handle = handle("Raise the weight", Vector3(0.34, 0.32, 0.24), Vector3(0.95, 1.0, 0.72), func(_player: Player) -> void: _press())
	Blocks.add_shape(self, "Post", Vector3(0.1, 1.0, 0.1), Vector3(0.95, 0.5, 0.7))
	_dust = make_dust(90, 1.7, 2.6)
	_dust.position.y = 0.05
	add_child(_dust)
	remember()
	MoonBase.outdoors(self)


## Dust thrown up where there is no air: every grain goes up and comes down like a stone.
static func make_dust(count: int, speed: float, seconds: float) -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	dust.emitting = false
	dust.one_shot = true
	dust.explosiveness = 0.96
	dust.amount = count
	dust.lifetime = seconds
	dust.gravity = Vector3.DOWN * MoonBase.GRAVITY
	dust.direction = Vector3.UP
	dust.spread = 72.0
	dust.initial_velocity_min = speed * 0.35
	dust.initial_velocity_max = speed
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.3
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.035
	var look := StandardMaterial3D.new()
	look.albedo_color = Color("9a968e")
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	speck.material = look
	dust.mesh = speck
	return dust


func _press() -> void:
	if _is_busy:
		return
	_is_busy = true
	sound("click", Vector3(0.95, 1, 0.7), -4.0, 0.7)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if not is_up:
		tween.tween_property(_weight, ^"position:y", HIGH, 3.0).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(func() -> void: _set_up(true))
		return
	var fall := sqrt(2.0 * (HIGH - LOW) / MoonBase.GRAVITY)
	tween.tween_method(func(t: float) -> void: _weight.position.y = HIGH - 0.5 * MoonBase.GRAVITY * t * t, 0.0, fall, fall)
	tween.tween_callback(func() -> void:
		sound("moon_lab_thump", Vector3.ZERO, 4.0)
		_dust.restart()
		var base := MoonBase.of(self)
		if base != null:
			base.tell(&"thump", {"at": global_position, "size": 1.0})
			var who := base.player()
			if who != null and who.global_position.distance_to(global_position) < 12.0:
				who.rumble = 0.012
				# The player's own tween, so it goes when they do.
				who.create_tween().tween_property(who, ^"rumble", 0.0, 0.5)
		MoonBase.enter(self, "thumper")
		Captions.say(self, "It comes up through the boots. The drum in the laboratory has it now."))
	# It bounces, slowly.
	tween.tween_property(_weight, ^"position:y", LOW + 0.22, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_weight, ^"position:y", LOW, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: _set_up(false))


func _set_up(now: bool) -> void:
	is_up = now
	_is_busy = false
	_weight.position.y = HIGH if now else LOW
	_handle.prompt = "Let it go" if now else "Raise the weight"


func capture() -> Variant:
	return is_up


func restore(state: Variant) -> void:
	_set_up(bool(state))
