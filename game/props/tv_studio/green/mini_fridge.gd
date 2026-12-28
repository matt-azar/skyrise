extends "res://game/props/hinged.gd"
## The green room's little fridge: orange soda, and a light that goes on.

const Snack := preload("res://game/props/tv_studio/green/snack.gd")

var _glow: OmniLight3D


func _init() -> void:
	door = Vector3(0.52, 0.76, 0.04)
	at = Vector3(0, 0.44, 0.27)
	material = AtticKit.ORANGE_GLOSS
	title = "fridge"
	right = true


func _ready() -> void:
	_glow = lamp(at + Vector3(0, door.y * 0.35, -0.1), Color("eaf2ff"), 0.0, 1.2)
	super()
	dress_door("chrome", 0.04)
	var face := door.z / 2.0 + 0.008
	rounded(Vector3(0.12, 0.035, 0.008), 0.003, Vector3(-door.x / 2.0, door.y / 2.0 - 0.14, face), "#efe6d2 r0.3", _hinge)
	for i: int in 5:
		var soda := Snack.new() as Prop
		soda.set(&"item", "soda")
		soda.position = Vector3(-0.15 + (i % 3) * 0.12, 0.315 if i < 3 else 0.08, 0.05 - (i % 2) * 0.03)
		add_child(soda)


func _swing(now: bool, instant := false) -> void:
	super(now, instant)
	_glow.light_energy = 0.6 if now else 0.0
