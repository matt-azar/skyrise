extends "res://game/props/tap.gd"
## A faucet over a basin in the makeup counter.


func _ready() -> void:
	spout = Vector3(0, 1.02, -0.02)
	fall = 0.27
	super()
