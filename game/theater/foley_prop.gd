class_name FoleyProp
extends Prop
## One noisemaker in the foley room. It moves a little when used.

## A recording in art/sounds.
@export var plays := ""
@export var prompt := "Use"
## How the part called "Moves" goes: shake, spin, tilt or bounce.
@export var motion := "shake"
## The space that counts as pointing at it, and its middle.
@export var reach: PackedFloat32Array = [0.5, 0.5, 0.4]
@export var middle: PackedFloat32Array = [0.0, 1.1, 0.0]

var _tween: Tween
var _place: Vector3
var _moving: Node3D


func _ready() -> void:
	_place = Vector3(middle[0], middle[1], middle[2])
	handle(prompt, Vector3(reach[0], reach[1], reach[2]), _place, func(_by: Player) -> void: play())
	_moving = pivot(_place)
	_build()
	Blocks.light_from_probes(self)


func play() -> void:
	sound(plays, _place, -2.0, randf_range(0.96, 1.05))
	var stage := get_tree().get_first_node_in_group(FoleyStage.GROUP) as FoleyStage
	if stage != null:
		stage.hit(plays)
	if _tween != null:
		_tween.kill()
	_moving.rotation = Vector3.ZERO
	_moving.position = _place
	_tween = create_tween()
	match motion:
		"spin":
			_tween.tween_property(_moving, "rotation:x", TAU * 3.0, 5.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		"tilt":
			_tween.tween_property(_moving, "rotation:z", 0.9, 1.6).set_trans(Tween.TRANS_SINE)
			_tween.tween_property(_moving, "rotation:z", -0.6, 2.4).set_trans(Tween.TRANS_SINE)
			_tween.tween_property(_moving, "rotation:z", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
		"bounce":
			for i: int in 6:
				_tween.tween_property(_moving, "position:y", _place.y + 0.05, 0.12)
				_tween.tween_property(_moving, "position:y", _place.y, 0.12)
		_:
			for i: int in 9:
				_tween.tween_property(_moving, "rotation:x", (0.13 if i % 2 == 0 else -0.13) * (1.0 - i / 9.0), 0.09)
			_tween.tween_property(_moving, "rotation:x", 0.0, 0.1)


func _build() -> void:
	match plays:
		"foley_thunder":
			box(Vector3(0.95, 1.45, 0.004), Vector3(0, -0.05, 0), "metal", _moving)
			for x: float in [-0.35, 0.35]:
				box(Vector3(0.012, 0.5, 0.012), Vector3(x, 0.92, 0), "#2a2420", _moving)
		"foley_wind":
			var drum := pivot(Vector3.ZERO, _moving)
			for i: int in 14:
				var slat := box(Vector3(0.62, 0.018, 0.05), Vector3(0, sin(TAU * i / 14) * 0.27, cos(TAU * i / 14) * 0.27), "wood", drum)
				slat.rotation.x = -TAU * i / 14 + PI / 2.0
			for x: float in [-0.29, 0.29]:
				cylinder(0.255, 0.02, Vector3(x, 0, 0), "walnut", drum).rotation.z = PI / 2.0
			box(Vector3(0.03, 0.16, 0.03), Vector3(0.36, 0.07, 0), "metal_dark", drum)
			cylinder(0.018, 0.1, Vector3(0.41, 0.14, 0), "wood", drum).rotation.z = PI / 2.0
		"foley_rain":
			cylinder(0.3, 0.09, Vector3.ZERO, "wood", _moving).rotation.x = PI / 2.0
			cylinder(0.28, 0.095, Vector3.ZERO, "#cdbb94 r0.8", _moving).rotation.x = PI / 2.0
		"foley_gong":
			lathe([Vector2(0, 0.02), Vector2(0.08, 0.025), Vector2(0.1, 0.0), Vector2(0.33, 0.0), Vector2(0.36, -0.05)], Vector3.ZERO, "brass", _moving).rotation.x = PI / 2.0
			lathe([Vector2(0.36, -0.05), Vector2(0.33, 0.0), Vector2(0.1, 0.0), Vector2(0.08, 0.025), Vector2(0, 0.02)], Vector3.ZERO, "brass", _moving).rotation.x = PI / 2.0
		"foley_hooves":
			for x: float in [-0.09, 0.09]:
				lathe([Vector2(0.075, 0), Vector2(0.078, 0.02), Vector2(0.06, 0.055), Vector2(0.03, 0.072), Vector2(0, 0.076)], Vector3(x, 0, 0), "#4a3020 r0.9", _moving)
		"foley_steps":
			for x: float in [-0.08, 0.08]:
				rounded(Vector3(0.09, 0.05, 0.26), 0.02, Vector3(x, 0.03, 0), "#17100d r0.3", _moving)
				rounded(Vector3(0.085, 0.09, 0.11), 0.03, Vector3(x, 0.08, -0.07), "#17100d r0.3", _moving)
		"foley_door":
			box(Vector3(0.5, 0.85, 0.04), Vector3.ZERO, "walnut", _moving)
			ball(0.028, Vector3(0.19, -0.02, 0.05), "brass", _moving)
		"foley_bell":
			lathe([Vector2(0.075, 0), Vector2(0.065, 0.02), Vector2(0.045, 0.075), Vector2(0.02, 0.095), Vector2(0, 0.1)], Vector3.ZERO, "brass", _moving)
			cylinder(0.014, 0.1, Vector3(0, 0.14, 0), "walnut", _moving)
		"foley_train":
			for x: float in [-0.03, 0.0, 0.03]:
				box(Vector3(0.026, 0.026, 0.2 + x), Vector3(x, 0.02, 0), "wood", _moving)
		"foley_siren":
			cylinder(0.035, 0.07, Vector3(0, 0.035, 0), "chrome", _moving).rotation.x = PI / 2.0
			cylinder(0.012, 0.05, Vector3(0, 0.035, 0.06), "chrome", _moving).rotation.x = PI / 2.0
		"foley_slapstick":
			for y: float in [0.0, 0.03]:
				var board := box(Vector3(0.07, 0.012, 0.42), Vector3(0, y + 0.01, 0), "wood", _moving)
				board.rotation.x = 0.03 if y > 0.0 else 0.0
		"foley_ratchet":
			cylinder(0.012, 0.16, Vector3(0, 0.05, 0.06), "walnut", _moving)
			box(Vector3(0.05, 0.045, 0.2), Vector3(0, 0.05, -0.04), "wood", _moving)
		"foley_flexatone":
			box(Vector3(0.05, 0.002, 0.18), Vector3(0, 0.03, 0), "chrome", _moving)
			box(Vector3(0.012, 0.012, 0.3), Vector3(0, 0.012, 0.03), "metal_dark", _moving)
		"foley_bowed":
			lathe([Vector2(0, 0.03), Vector2(0.05, 0.03), Vector2(0.09, 0.008), Vector2(0.23, 0.0)], Vector3.ZERO, "brass", _moving)
			lathe([Vector2(0.23, 0.0), Vector2(0.09, 0.008), Vector2(0.05, 0.03), Vector2(0, 0.03)], Vector3.ZERO, "brass", _moving)
