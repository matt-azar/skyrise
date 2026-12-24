class_name RestPastrySinker
extends Node
## Lets a soufflé down slowly from the moment it leaves the oven, wherever it is. A long
## walk costs it a little.

const SECONDS := 110.0
const LOWEST := 0.42 # As far as it goes.
const COST := 0.18 # What all of that takes off the quality.

var data: Dictionary
var top: Node3D

var _hat: Node3D
var _side: Node3D


func _ready() -> void:
	_hat = top.get_node(^"Hat") as Node3D
	_side = top.get_node(^"Side") as Node3D


func _process(delta: float) -> void:
	var rise := float(data.get("rise", 1.0))
	var full := float(data.get("full", rise))
	var floor_at := full * LOWEST
	if rise <= floor_at or float(data.get("left", 1.0)) <= 0.0:
		set_process(false)
		return
	data["full"] = full
	var now := maxf(rise - full * (1.0 - LOWEST) * delta / SECONDS, floor_at)
	data["rise"] = now
	data["quality"] = maxf(float(data.quality) - COST * (rise - now) / (full * (1.0 - LOWEST)), 0.0)
	var tall := RestPastrySouffleDish.height(now)
	_side.scale.y = tall
	_hat.position.y = tall
