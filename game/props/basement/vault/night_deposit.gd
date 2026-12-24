extends Prop
## The night deposit. As a chute in the wall it takes an envelope and lets it fall.
## As the box below (`is_box`) it holds what fell, and one more.

const DROPPED := "vault:night_deposits"

@export var is_box := false

var _flap: Node3D
var _pile: Array[MeshInstance3D] = []


func _ready() -> void:
	if is_box:
		_build_box()
		Facts.fact_changed.connect(func(id: String, _value: Variant) -> void:
			if id == DROPPED:
				_show())
		_show()
		return
	rounded(Vector3(0.62, 0.72, 0.05), 0.01, Vector3(0, 0, 0.025), "vault_bronze")
	box(Vector3(0.44, 0.2, 0.012), Vector3(0, -0.06, 0.05), "#0b0a09 r0.9")
	words("NIGHT DEPOSIT", 0.062, Vector3(0, 0.22, 0.053), Color("f0dcae"), "serif_bold")
	words("Drop, and trust.", 0.034, Vector3(0, 0.14, 0.053), Color("f0dcae"), "serif")
	_flap = pivot(Vector3(0, -0.17, 0.06))
	rounded(Vector3(0.44, 0.2, 0.016), 0.005, Vector3(0, 0.1, 0), "hotel_brass", _flap)
	tube([Vector3(-0.08, 0.15, 0.01), Vector3(-0.08, 0.15, 0.045), Vector3(0.08, 0.15, 0.045), Vector3(0.08, 0.15, 0.01)], 0.007, "hotel_brass", _flap)
	handle("Drop an envelope in", Vector3(0.6, 0.6, 0.12), Vector3(0, -0.03, 0.06), _drop)


func _drop(_player: Player) -> void:
	var count := int(Facts.value(DROPPED, 0)) + 1
	Facts.put(DROPPED, count)
	sound("vault_chute", Vector3.ZERO, -2.0)
	Captions.say(self, "It falls for a good deal longer than one floor." if count == 1 else "Down it goes. That makes %d." % count)
	var tween := create_tween()
	tween.tween_property(_flap, "rotation:x", 1.0, 0.2)
	tween.tween_interval(0.25)
	tween.tween_property(_flap, "rotation:x", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE)


func _build_box() -> void:
	box(Vector3(0.7, 0.03, 0.5), Vector3(0, 0.3, 0), "vault_steel")
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.03, 0.55, 0.5), Vector3(side * 0.35, 0.275, 0), "vault_steel")
		box(Vector3(0.7, 0.55, 0.03), Vector3(0, 0.275, side * 0.25), "vault_steel")
	cylinder(0.14, 2.6, Vector3(0, 2.2, -0.12), "vault_bronze")
	BarMesh.merge(self)
	Blocks.add_shape(self, "Solid", Vector3(0.7, 0.55, 0.5), Vector3(0, 0.275, 0))
	for i: int in 14:
		var letter := box(Vector3(0.2, 0.008, 0.11), Vector3(randf_range(-0.18, 0.18), 0.32 + i * 0.012, randf_range(-0.1, 0.12)), ["#e6dcc0 r0.8", "#d8caa4 r0.8", "#c9b48a r0.8"][i % 3])
		letter.rotation = Vector3(randf_range(-0.1, 0.1), randf_range(-1.2, 1.2), randf_range(-0.1, 0.1))
		_pile.append(letter)
	handle("Count the envelopes", Vector3(0.72, 0.5, 0.52), Vector3(0, 0.45, 0), func(_player: Player) -> void:
		var count := int(Facts.value(DROPPED, 0))
		sound("rustle", Vector3(0, 0.4, 0), -8.0)
		Captions.say(self, "One envelope. It is addressed to the next person to look." if count == 0 else "You dropped %d. There are %d." % [count, count + 1]))


func _show() -> void:
	for i: int in _pile.size():
		_pile[i].visible = i <= int(Facts.value(DROPPED, 0))
