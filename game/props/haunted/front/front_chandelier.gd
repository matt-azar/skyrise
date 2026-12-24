class_name HauntedFrontChandelier
extends HauntedProp
## The stairwell's chandelier, on a chain through two storeys. The windlass in
## the gallery lowers it to the hall, where its candles can be lit. The origin
## is the hall floor under it, and its still parts are data on another prop.

const GROUP := &"haunted_front_chandelier"
const HIGH := 4.55
const LOW := 1.35
const CEILING := 7.28

@export var lit := false

var is_low := false

var _body: Node3D
var _chain: Node3D
var _flames: Array[HauntedFlame] = []
var _light: OmniLight3D
var _use: Interactable
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_body = pivot(Vector3(0, HIGH, 0))
	_chain = pivot(Vector3(0, CEILING, 0))
	cylinder(0.011, 1.0, Vector3(0, -0.5, 0), "haunted_iron", _chain)
	lathe([Vector2(0.0, 0), Vector2(0.03, 0.0), Vector2(0.1, 0.06), Vector2(0.16, 0.07), Vector2(0.17, 0.1), Vector2(0, 0.1)], Vector3(0, CEILING - 0.1, 0), "haunted_brass")
	_make()
	_light = lamp(Vector3(0, -0.15, 0), HauntedFlame.WARM, 1.5, 9.0, _body)
	_use = handle("", Vector3(1.3, 0.7, 1.3), Vector3(0, 0.25, 0), func(_by: Player) -> void: set_lit(not lit, true), _body)
	var house := HauntedHouse.of(self)
	if house != null:
		house.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"wake":
				set_lit(true)
				lower(false))
	set_lit(lit)
	lower(false, true)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	_light.visible = now
	_use.prompt = "Snuff the candles" if now else "Light the candles"
	for i: int in _flames.size():
		_flames[i].lit = now
	if heard:
		sound("hotel_match" if now else "hotel_snuff", _body.position, -6.0)


func lower(now: bool, instant := false) -> void:
	is_low = now
	_use.enabled = now
	_use.collision_layer = Interactable.LAYER if now else 0
	var goal := LOW if now else HIGH
	if _tween != null:
		_tween.kill()
	if instant:
		_hang(goal)
		return
	_tween = create_tween()
	_tween.tween_method(_hang, _body.position.y, goal, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func capture() -> Variant:
	return {"lit": lit, "low": is_low}


func restore(state: Variant) -> void:
	set_lit(state.lit)
	lower(state.low, true)


func _hang(y: float) -> void:
	_body.position.y = y
	_chain.scale.y = CEILING - y - 0.62


func _make() -> void:
	var brass := "haunted_brass"
	lathe([Vector2(0, -0.34), Vector2(0.02, -0.33), Vector2(0.035, -0.3), Vector2(0.018, -0.26), Vector2(0.08, -0.2), Vector2(0.11, -0.12), Vector2(0.06, -0.04), Vector2(0.03, 0.02), Vector2(0.03, 0.16), Vector2(0.07, 0.24), Vector2(0.05, 0.34), Vector2(0.025, 0.4), Vector2(0.02, 0.56), Vector2(0.04, 0.6), Vector2(0, 0.62)], Vector3.ZERO, brass, _body)
	var tiers: Array[Array] = [[8, 0.72, 0.1, 0.0], [4, 0.38, 0.36, 0.4]]
	for tier: Array in tiers:
		for i: int in int(tier[0]):
			var turn := Basis(Vector3.UP, TAU * i / float(tier[0]) + float(tier[3]))
			var out := float(tier[1])
			var up := float(tier[2])
			var path: Array[Vector3] = []
			for step: int in 13:
				var t := step / 12.0
				path.append(turn * Vector3(0.03 + (out - 0.03) * t, up - 0.12 - sin(t * PI * 1.15) * 0.13 + 0.1 * t * t, 0))
			var end := path[-1]
			tube(path, 0.009, brass, _body)
			lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.05, 0.022), Vector2(0.052, 0.028), Vector2(0.016, 0.022), Vector2(0.016, 0.055), Vector2(0, 0.055)], end, brass, _body)
			lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.011, 0.1), Vector2(0, 0.102)], end + Vector3(0, 0.05, 0), "haunted_wax", _body)
			_flames.append(HauntedFlame.add_to(_body, end + Vector3(0, 0.155, 0), 1.3))
			for drop: int in 2: # Jet beads instead of crystal: this is a house of business.
				part(HauntedShapes.sphere(Vector3(0.018, 0.034, 0.018), Blocks.material("#0a0a0e r0.06"), 8), end + Vector3(0, -0.03 - drop * 0.036, 0), _body)
		var ring: Array[Vector3] = []
		for i: int in 33:
			var around := TAU * i / 32.0
			ring.append(Vector3(cos(around) * float(tier[1]) * 0.62, float(tier[2]) - 0.235, sin(around) * float(tier[1]) * 0.62))
		tube(ring, 0.006, brass, _body)
