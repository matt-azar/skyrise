class_name RomeCapitolStain
extends Prop
## "Even at the base of Pompey's statue / Which all the while ran blood." It washes off
## with the sponge from the basin, and comes back when nobody is looking.

const SCRUBS := 6
const RETURNS := 12.0

var amount := 1.0
var washed := 0

var _material: ShaderMaterial
var _touch: Interactable


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = load("res://game/props/rome/capitol_stain.gdshader") as Shader
	var pool := PlaneMesh.new()
	pool.size = Vector2(1.5, 1.05)
	pool.material = _material
	part(pool, Vector3(0, 0.006, 0.52)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_touch = handle("Scrub the stain", Vector3(1.2, 0.1, 0.85), Vector3(0, 0.05, 0.55), _scrub)
	remember()
	_show(amount)


func _scrub(player: Player) -> void:
	var sponge := Hands.of(player).item
	if sponge == null or sponge.id != RomeCapitolBasin.SPONGE:
		Captions.say(self, "It is old and dry, and it shines. There is a sponge in the basin.", 4.0)
		return
	if int(sponge.data.get("dirt", 0)) >= RomeCapitolBasin.FULL:
		Captions.say(self, "The sponge only moves it about. Wring it out.", 3.0)
		return
	RomeCapitolBasin.dirty(sponge, int(sponge.data.get("dirt", 0)) + 1)
	sound("rome_capitol_scrub", Vector3(0, 0, 0.5), -4.0, randf_range(0.92, 1.08))
	_show(maxf(amount - 1.0 / SCRUBS, 0.0))
	if amount < 0.02:
		_show(0.0)
		washed += 1
		Captions.say(self, "Clean. The marble is quite white." if washed == 1 else "Clean, again.", 3.5)
		_come_back()


func _come_back() -> void:
	await get_tree().create_timer(RETURNS, false).timeout
	var rome := Rome.of(self)
	if rome == null:
		_show(1.0)
	else:
		rome.when_unseen(self, Vector3(0, 0.05, 0.5), _show.bind(1.0))


func _show(now: float) -> void:
	amount = now
	_material.set_shader_parameter(&"amount", amount)
	RomeCapitol.allow(_touch, amount > 0.0)


func capture() -> Dictionary:
	return {"washed": washed}


func restore(state: Dictionary) -> void:
	washed = int(state.get("washed", 0))
	_show(1.0) # Of course.
