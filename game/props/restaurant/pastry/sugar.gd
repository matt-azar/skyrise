class_name RestPastrySugar
extends RestPastryWork
## Pulled sugar. A lump lies soft under its lamp. Pull it wide and fold it back until the
## amber turns to satin, then make a rose, a swan or a bubble. It stiffens while it is
## pulled away from the lamp, and softens again when it is let go.

enum Step {PULL, CHOOSE, SHAPE}

const TOP := 0.9
const MAT := Vector3(0, TOP + 0.008, 0.09)
const PULLS := 11.0
const KINDS: Array[String] = ["rose", "swan", "bubble"]
const WARM_HINT := "Hold and pull from side to side, or hold Space.   Let go to warm it under the lamp"
const SHAPE_HINTS: Dictionary[String, String] = {
	"rose": "Hold to pull a petal, let go to set it",
	"swan": "Hold to pull the neck, and then each feather. Let go to set it",
	"bubble": "Hold to blow. Let go before it is too thin",
}
const PULL_TIME := 1.1 # Seconds for a petal of the usual length.
const BURSTS := 1.25

var step := Step.PULL
var shine := 0.0
var warmth := 1.0
var kind := ""
var parts: Array = []
var lamp_on := true

var _lump: Node3D
var _left: MeshInstance3D
var _right: MeshInstance3D
var _rope: MeshInstance3D
var _paint: StandardMaterial3D
var _made: Node3D
var _growing := -1.0
var _wide := 0.0
var _is_wide := false
var _clock := 0.0
var _light: OmniLight3D
var _bulb: MeshInstance3D
var _lamp_handle: Interactable
var _creaked := 0.0


func _ready() -> void:
	remember()
	_lump = pivot(MAT)
	_lump.scale = Vector3.ONE * 1.35
	_paint = fresh("#d98a2a r0.12 a0.86")
	_left = part(Shapes.sphere(Vector3(0.1, 0.06, 0.08), Blocks.material("#ffffff"), 22), Vector3.ZERO, _lump)
	_right = part(Shapes.sphere(Vector3(0.1, 0.06, 0.08), Blocks.material("#ffffff"), 22), Vector3.ZERO, _lump)
	var strand := CylinderMesh.new()
	strand.top_radius = 1.0
	strand.bottom_radius = 1.0
	strand.height = 1.0
	strand.radial_segments = 14
	_rope = part(strand, Vector3.ZERO, _lump)
	_rope.visibility_range_end = 0.0
	_rope.rotation.z = PI / 2.0
	for piece: MeshInstance3D in [_left, _right, _rope]:
		piece.material_override = _paint
	# The lamp hangs over the mat from its bent stem.
	var shade := pivot(Vector3(0.08, 1.31, -0.05))
	shade.rotation.x = 0.3
	lathe([Vector2(0.085, 0), Vector2(0.06, 0.05), Vector2(0.03, 0.08), Vector2(0.014, 0.1), Vector2(0, 0.1)], Vector3.ZERO, "#7fa89c r0.4", shade)
	lathe([Vector2(0, 0.09), Vector2(0.026, 0.07), Vector2(0.056, 0.045), Vector2(0.08, 0.002)], Vector3.ZERO, "#f4e6c4 r0.5", shade)
	_bulb = ball(0.022, Vector3(0, 0.03, 0), "#ffca7a r1 g3", shade)
	_light = lamp(Vector3(0.05, 1.28, 0.02), Color("ffc27a"), 0.8, 1.6)
	_lamp_handle = handle("", Vector3(0.2, 0.18, 0.18), Vector3(0.12, 1.37, -0.06), func(_player: Player) -> void:
		lamp_on = not lamp_on
		sound("click", _light.position, -10.0)
		_show())
	open_work("Pull sugar", Vector3(1.0, 0.3, 0.32), Vector3(0, 1.05, 0.2), Vector3(0, 1.5, 0.72), Vector3(0, 0.96, 0.06))
	plane = 0.94
	Blocks.light_from_probes(self)
	_show()
	restore({"step": 2, "kind": "rose", "parts": [0.9, 1.0, 0.8, 1.0, 1.1, 0.9, 1.2, 1.0, 1.0], "shine": 1.0}) # SAMPLE


func capture() -> Variant:
	return {"step": step, "shine": shine, "warmth": warmth, "kind": kind, "parts": parts, "lamp": lamp_on}


func restore(state: Variant) -> void:
	var was := state as Dictionary
	step = clampi(int(was.get("step", 0)), 0, Step.SHAPE) as Step
	shine = float(was.get("shine", 0.0))
	warmth = float(was.get("warmth", 1.0))
	kind = String(was.get("kind", ""))
	parts = (was.get("parts", []) as Array).duplicate()
	lamp_on = bool(was.get("lamp", true))
	if step == Step.SHAPE and not KINDS.has(kind):
		step = Step.CHOOSE
	_show()


func _begun() -> void:
	if not lamp_on:
		Captions.say(self, "The sugar lamp is off. The sugar will get hard.")
	_tell()


func _tell() -> void:
	match step:
		Step.PULL:
			work.say_hint(WARM_HINT)
		Step.CHOOSE:
			work.say_hint("Choose with the number keys")
			Captions.offer(self, ["A rose", "A swan", "A bubble"])
		Step.SHAPE:
			work.say_hint(SHAPE_HINTS[kind])


func _answered(which: int) -> void:
	if step == Step.CHOOSE and which < KINDS.size():
		choose(KINDS[which])


func choose(what: String) -> void:
	kind = what
	parts = []
	step = Step.SHAPE
	Captions.offer(self, [])
	_tell()
	_show()


func _pressed() -> void:
	_clock = 0.0
	if step == Step.SHAPE:
		_growing = 0.05


func _released() -> void:
	if step == Step.SHAPE and _growing >= 0.0:
		_set_part()
	_growing = -1.0


func _process(delta: float) -> void:
	if step == Step.PULL:
		var goal := 0.0
		if is_down:
			_clock += delta
			goal = 0.5 - 0.5 * cos(_clock * 7.0) if by_key else clampf((absf(hand.x - MAT.x) - 0.04) / 0.2, 0.0, 1.0)
		var stiff := clampf((0.45 - warmth) / 0.45, 0.0, 1.0)
		_wide = move_toward(_wide, goal * lerpf(1.0, 0.7, stiff), delta * lerpf(7.0, 2.2, stiff))
		if _wide > 0.5 and not _is_wide:
			_is_wide = true
			sound("restaurant_pastry_pull", MAT, -10.0, 0.9 + shine * 0.3)
		elif _wide < 0.22 and _is_wide:
			_is_wide = false
			pull()
		if is_down:
			warmth = maxf(warmth - delta * 0.05, 0.0)
			_creaked -= delta
			if warmth < 0.25 and _creaked <= 0.0 and _wide > 0.2:
				_creaked = 3.0
				sound("restaurant_pastry_creak", MAT, -8.0)
				Captions.say(self, "The sugar is getting stiff. Let go to warm it under the lamp.")
		elif lamp_on:
			warmth = minf(warmth + delta * 0.3, 1.0)
		_show_lump()
	elif step == Step.SHAPE and is_down and _growing >= 0.0:
		_growing += delta / PULL_TIME * (0.55 if kind == "bubble" else 1.0)
		if kind == "bubble" and _growing > BURSTS:
			_burst()
			return
		_growing = minf(_growing, 1.9)
		_show_piece()


## One fold of the lump.
func pull() -> void:
	shine = minf(shine + (1.0 / PULLS) * lerpf(0.3, 1.0, clampf(warmth / 0.4, 0.0, 1.0)), 1.0)
	if shine >= 0.999:
		step = Step.CHOOSE
		is_down = false
		_wide = 0.0
		sound("restaurant_pastry_glint", MAT, -10.0)
		Captions.say(self, "The sugar is ready. Choose what to make.")
		if work.in_use():
			_tell()
	_show()


func _set_part() -> void:
	parts.append(snappedf(_growing, 0.01))
	_growing = -1.0
	sound("hotel_clink", MAT, -20.0, 1.3)
	if parts.size() >= RestPastryShowpiece.NEEDS[kind]:
		_finish_piece()
	else:
		if kind == "rose" and parts.size() == 8:
			work.say_hint("Hold to pull a leaf, let go to set it")
		_show()


## Too thin. It is a lump again.
func _burst() -> void:
	_growing = -1.0
	is_down = false
	sound("restaurant_pastry_tink", MAT + Vector3.UP * 0.1, -6.0)
	Captions.say(self, "The bubble broke. Hold for a shorter time.")
	_show()


func _finish_piece() -> void:
	var data := {"kind": kind, "parts": parts.duplicate(), "shine": shine}
	step = Step.PULL
	shine = 0.0
	warmth = 1.0
	parts = []
	kind = ""
	_show()
	var player := work.player
	if player == null:
		return
	work.leave()
	Hands.of(player).take(RestPastryShowpiece.held(data))
	Captions.say(self, "You can put it on the glass shelf.")


func _show_lump() -> void:
	var satin := smoothstep(0.1, 1.0, shine)
	_paint.albedo_color = Color("d98a2a").lerp(Color("f3d3c6"), satin)
	_paint.albedo_color.a = lerpf(0.86, 1.0, minf(satin * 2.0, 1.0))
	_paint.metallic = 0.35 * satin
	_paint.roughness = lerpf(0.12, 0.22, satin)
	var apart := 0.02 + 0.19 * _wide
	_left.position = Vector3(-apart, 0.028, 0)
	_right.position = Vector3(apart, 0.028, 0)
	var fat := lerpf(1.0, 0.62, _wide)
	_left.scale = Vector3.ONE * fat
	_right.scale = Vector3.ONE * fat
	_rope.position = Vector3(0, 0.028 - 0.012 * _wide, 0)
	_rope.scale = Vector3(lerpf(0.028, 0.009, _wide), apart * 2.0, lerpf(0.034, 0.016, _wide))


func _show_piece() -> void:
	if _made != null:
		_made.queue_free()
		_made = null
	if step != Step.SHAPE:
		return
	var now := parts.duplicate()
	if _growing >= 0.0:
		now.append(snappedf(_growing, 0.05))
	if kind == "bubble" and now.is_empty():
		now.append(0.0)
	_made = RestPastryShowpiece.draw(self, {"kind": kind, "parts": now, "shine": shine})
	_made.position = MAT + Vector3(0, 0, -0.02)
	_made.scale = Vector3.ONE * 1.5


func _show() -> void:
	_lump.visible = step != Step.SHAPE
	_light.visible = lamp_on
	_bulb.visible = lamp_on
	_lamp_handle.prompt = "Turn off the sugar lamp" if lamp_on else "Turn on the sugar lamp"
	_show_lump()
	_show_piece()
