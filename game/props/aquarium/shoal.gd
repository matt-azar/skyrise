class_name Shoal
extends Node3D
## Some animals of one kind in a tank.

var tank: Tank
var species := ""
var count := 0


func _init(new_tank: Tank, new_species: String, new_count: int) -> void:
	tank = new_tank
	species = new_species
	count = new_count
	name = new_species.to_pascal_case()
