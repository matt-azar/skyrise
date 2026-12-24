class_name HauntedDuck
extends HauntedNursery
## A rubber duck that is never where you left it. It has a list of places, in
## plan coordinates with a height above the floor, and takes the next one
## whenever nobody can see it.

@export var places: Array = []

var place := 0

var _toy: Node3D
var _moved := 0


func _ready() -> void:
	remember()
	_toy = (load("res://art/models/rubber_duck_toy/rubber_duck_toy.gltf") as PackedScene).instantiate() as Node3D
	_toy.scale = Vector3.ONE * 0.36
	add_child(_toy)
	Blocks.light_from_probes(self)
	handle("Squeeze the duck", Vector3(0.13, 0.13, 0.13), Vector3(0, 0.055, 0), func(_by: Player) -> void:
		sound("penthouse_bedroom_duck", Vector3.ZERO, -6.0, randf_range(0.94, 1.08))
		var tween := create_tween()
		tween.tween_property(_toy, ^"scale", Vector3(0.4, 0.26, 0.4), 0.08)
		tween.tween_property(_toy, ^"scale", Vector3.ONE * 0.36, 0.25).set_trans(Tween.TRANS_BACK)
		_moved += 1
		if _moved == 4:
			say("It has your number."))
	HauntedHouse.behind_back(self, 9.0, Vector3(0, 0.06, 0), func() -> void:
		if away() > 2.0 and places.size() > 1:
			_go((place + 1) % places.size()))
	if not places.is_empty():
		_go(0)


func more() -> Variant:
	return place


func restore_more(saved: Variant) -> void:
	_go(int(saved) % maxi(places.size(), 1))


func _go(to: int) -> void:
	place = to
	var spot: Array = places[to]
	# The floor under the prop is where it was first put, less its own height.
	if not has_meta(&"ground"):
		set_meta(&"ground", position.y - float(places[0][1]))
	position = Vector3(spot[0], float(get_meta(&"ground")) + float(spot[1]), spot[2])
	rotation.y = deg_to_rad(float(spot[3]))
