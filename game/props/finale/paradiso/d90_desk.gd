class_name D90Desk
extends Prop
## The desk that carries the book of Boethius, the eighth light. Its open page can be read.

const PAGE := "res://game/props/document.tscn" ## Not preloaded: see "Code" in CLAUDE.md.
const SLOPE := deg_to_rad(38.0)


func _ready() -> void:
	var hall := D90Hall.of(self)
	var paint := hall.gold()
	hall.put("desk", paint, Vector3.ZERO, self)
	hall.put("book", paint, Vector3.ZERO, self)
	var page := (load(PAGE) as PackedScene).instantiate() as Node3D
	page.set(&"text", "finale_d90/boethius")
	page.rotation.x = SLOPE
	page.position = Vector3(0, 1.12, 0.02) + Basis(Vector3.RIGHT, -deg_to_rad(52.0)) * Vector3(0.165, 0.0, 0.078)
	add_child(page)
