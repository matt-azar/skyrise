extends Prop
## Mt. Harrow. A spoon of soda, then the vinegar.
##
## The foam is one mesh that tools/school/eruption.gd ran down the model, moved by
## eruption.gdshader. It is made the first time it is needed, and afterwards it stays
## as a stain on the paint.

const RIM := Vector3(0, 0.33, 0)
const FOAM := "res://art/models/school_machines/eruption.res"
const FOAM_LOOK := preload("res://game/props/school/eruption.gdshader")
const AGAIN := 9.0 ## Seconds after which it can be set off once more.
const STILL := 34.0 ## Seconds until the last of it is dry.
const SPITS := 4.2

var soda := false
var times := 0
var age := STILL

var _handle: Interactable
var _powder: MeshInstance3D
var _foam: MeshInstance3D
var _look: ShaderMaterial
var _spray: CPUParticles3D
var _busy := false


func _ready() -> void:
	remember()
	set_process(false)
	_powder = cylinder(0.028, 0.004, RIM + Vector3(0, -0.02, 0), "#f4f2ec r1")
	_handle = handle("", Vector3(0.46, 0.36, 0.46), Vector3(0, 0.18, 0), func(_player: Player) -> void: use())
	_show()


func capture() -> Variant:
	return [soda, times]


func restore(state: Variant) -> void:
	soda = state[0]
	times = int(state[1])
	if times > 0:
		_make_foam()
	_show()


func use() -> void:
	if _busy:
		return
	if not soda:
		soda = true
		sound("school_pour", RIM, -14.0, 1.8)
	else:
		sound("school_pour", RIM, -8.0)
		go_off()
	_show()


func go_off() -> void:
	_busy = true
	times += 1
	soda = false
	_show()
	await get_tree().create_timer(0.7, false).timeout
	sound("school_volcano", RIM, -5.0)
	fact("school_volcano")
	_make_foam()
	_look.set_shader_parameter(&"stain", 1.0 if times > 1 else 0.0)
	age = 0.0
	set_process(true)


func _process(delta: float) -> void:
	age += delta
	_look.set_shader_parameter(&"age", age)
	_spit(age < SPITS)
	if age > AGAIN:
		_busy = false
	if age >= STILL:
		set_process(false)


## The eruption `at` seconds after it began, held still. For pictures.
func show_moment(at: float) -> void:
	_make_foam()
	set_process(false)
	_spit(at < SPITS)
	age = at
	_look.set_shader_parameter(&"age", at)


func _make_foam() -> void:
	if _foam != null:
		return
	_look = ShaderMaterial.new()
	_look.shader = FOAM_LOOK
	_look.set_shader_parameter(&"age", STILL)
	_look.set_shader_parameter(&"stain", 1.0)
	_foam = part(load(FOAM) as Mesh, Vector3.ZERO)
	_foam.material_override = _look
	_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_foam.visibility_range_end = SMALL_REACH


## Drops thrown up by the bursting bubbles, while it foams.
func _spit(on: bool) -> void:
	if on and _spray == null:
		_spray = CPUParticles3D.new()
		_spray.mesh = Shapes.sphere(Vector3.ONE * 0.006, Blocks.material("#d8421a r0.15"), 6)
		_spray.position = RIM + Vector3(0, 0.03, 0)
		_spray.amount = 26
		_spray.lifetime = 0.42
		_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_spray.emission_sphere_radius = 0.026
		_spray.direction = Vector3.UP
		_spray.spread = 38.0
		_spray.initial_velocity_min = 0.35
		_spray.initial_velocity_max = 1.0
		_spray.gravity = Vector3.DOWN * 7.0
		_spray.scale_amount_min = 0.35
		add_child(_spray)
	elif not on and _spray != null:
		if is_instance_valid(_spray):
			_spray.one_shot = true
			_spray.emitting = false
			get_tree().create_timer(1.0, false).timeout.connect(_spray.queue_free)
		_spray = null


func _show() -> void:
	_handle.prompt = "Pour the vinegar" if soda else "Put in the soda"
	_powder.visible = soda
