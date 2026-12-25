class_name SubwayGlove
extends Prop
## A lost left glove. Five are about the station, and the rack in the parcel office
## has a peg for each.

const KINDS: Array[String] = ["kid", "wool", "chamois", "child", "cotton"]
const WORDS: Array[String] = ["Brown kid, a lady's. There is a ticket stub inside.", "Black wool, darned at the thumb.", "Chamois, a driver's. The palm is worn.", "Green knitted, a child's. It has a string for the other glove.", "White cotton, a motorman's."]

@export_range(0, 4) var which := 0

var _handle: Interactable
var _shown: Node3D


func _ready() -> void:
	add_to_group(&"subway_gloves")
	_shown = pivot(Vector3.ZERO)
	build(which, _shown)
	_handle = handle("Pick up the glove", Vector3(0.24, 0.14, 0.26), Vector3(0, 0.05, 0), func(player: Player) -> void:
		show_it(false)
		sound("subway_paper", Vector3.ZERO, -16.0)
		Hands.of(player).take(held(which)))


func show_it(here: bool) -> void:
	_shown.visible = here
	_handle.enabled = here


static func held(number: int) -> Held:
	var item := Held.new(StringName("subway_glove:%d" % number), "Left glove", Vector3(0.12, 0.03, 0.2))
	item.verb = "Look closer"
	item.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.3, 0)), Vector3(0.18, -0.22, -0.42))
	build(number, item)
	item.on_use = func(player: Player) -> void: Captions.say(player, WORDS[number])
	return item


static func build(number: int, parent: Node3D) -> void:
	var made := (load("res://art/models/basement_glove_%s/basement_glove_%s.gltf" % [KINDS[number], KINDS[number]]) as PackedScene).instantiate() as Node3D
	if number == 3:
		made.scale *= 0.72
	parent.add_child(made)
