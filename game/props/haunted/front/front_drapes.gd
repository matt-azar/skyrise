class_name HauntedFrontDrapes
extends HauntedProp
## A pair of heavy curtains on a brass rod, to draw and open. The origin is the
## middle of the rod, on the wall.

@export var width := 1.5
@export var height := 2.6
@export var cloth := "haunted_velvet_plum"
@export var drawn := false

var _sides: Array[Node3D] = []
var _use: Interactable


func _ready() -> void:
	remember()
	cylinder(0.014, width + 0.3, Vector3(0, 0, 0.13), "haunted_brass").rotation.z = PI / 2.0
	var material := (Blocks.material(cloth) as StandardMaterial3D).duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side: float in [-1.0, 1.0]:
		ball(0.032, Vector3(side * (width / 2.0 + 0.16), 0, 0.13), "haunted_brass")
		var half := pivot(Vector3(side * (width / 2.0 + 0.1), 0, 0.13))
		var wide := width / 2.0 + 0.1
		part(HauntedFrontKit.drape(wide, height, 6, 0.09, material), Vector3(-side * wide / 2.0, 0, 0), half)
		_sides.append(half)
		cylinder(0.02, 0.13, Vector3(side * (width / 2.0 + 0.13), 0.0, 0.065), "haunted_brass").rotation.x = PI / 2.0
	_use = handle("", Vector3(width + 0.3, 0.9, 0.08), Vector3(0, -height * 0.55, 0.2), func(_by: Player) -> void: draw(not drawn))
	draw(drawn, true)


func draw(now: bool, instant := false) -> void:
	drawn = now
	_use.prompt = "Open the curtains" if now else "Draw the curtains"
	var goal := Vector3(1.0, 1.0, 1.0) if now else Vector3(0.36, 1.0, 1.35)
	for half: Node3D in _sides:
		if instant:
			half.scale = goal
		else:
			create_tween().tween_property(half, ^"scale", goal, 1.1).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("penthouse_bedroom_curtain", Vector3(0, -0.4, 0.1), -8.0, 0.85)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	draw(bool(state), true)
