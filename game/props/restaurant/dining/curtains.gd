extends Prop
## The curtains of one window. The rod and the carved frame come from data.

const HIGH := 3.0
const REACH := 1.24 # From the middle of the window to the end of the rod.
const GATHERED := 0.26

@export var drawn := false

var _sides: Array[Node3D] = []
var _ties: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * REACH, HIGH, 0.11))
		half.rotation.y = 0.0 if side < 0.0 else PI
		part(RestDiningCloth.pleated(1.0, HIGH - 0.03, 8, 0.03, "rest_velvet_loose"), Vector3.ZERO, half)
		_sides.append(half)
		var tie := pivot(Vector3(side * (REACH - 0.17), 1.15, 0.12))
		tube([Vector3(-0.17, 0.07, -0.06), Vector3(-0.15, 0.0, 0.05), Vector3(0, -0.03, 0.06), Vector3(0.15, 0.0, 0.05), Vector3(0.17, 0.07, -0.06)], 0.013, "#b08a45 r0.6 m0.4", tie)
		lathe([Vector2(0, -0.26), Vector2(0.026, -0.26), Vector2(0.018, -0.12), Vector2(0.024, -0.1), Vector2(0.012, -0.05), Vector2(0, -0.03)], Vector3(-side * 0.1, 0.0, 0.055), "#b08a45 r0.6 m0.4", tie)
		_ties.append(tie)
		_handles.append(handle("", Vector3(0.36, 2.2, 0.16), Vector3.ZERO, func(_player: Player) -> void: draw_to(not drawn)))
	Blocks.light_from_probes(self)
	draw_to(drawn, true)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	draw_to(bool(state), true)


func draw_to(now: bool, instant := false) -> void:
	drawn = now
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_handles[i].prompt = "Open the curtains" if now else "Close the curtains"
		_handles[i].position = Vector3(side * (0.22 if now else REACH - 0.17), 1.4, 0.12)
		_ties[i].visible = not now
		var to := REACH + 0.01 if now else REACH * GATHERED
		if instant:
			_sides[i].scale.x = to
		else:
			create_tween().tween_property(_sides[i], "scale:x", to, 1.1).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("hotel_curtain", Vector3(0, HIGH, 0.1), -8.0)
