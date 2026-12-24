class_name HauntedMourner
extends Prop
## A stone woman with a moth's wings who weeps on her plinth. She moves only
## while nobody can see her, and always toward the visitor. All she has ever
## wanted is to give somebody the lily.

const HOME := Vector3(0, 0.42, 0)
## Nearer than this she waits, however long nobody looks.
const POLITE := 2.0
const ARRIVED := 3.4

## Where else she may stand, as [x, z] on the floor, out of everybody's way.
@export var spots: Array = []

var pose := "weep"
var stands := -1 # A place in `spots`, or -1 on the plinth.
var has_given := false

var _body: StaticBody3D
var _figure: MeshInstance3D
var _lily: Node3D
var _take: Interactable


func _ready() -> void:
	_body = StaticBody3D.new()
	_body.position = HOME
	add_child(_body)
	Blocks.add_shape(_body, "Shape", Vector3(0.6, 1.75, 0.5), Vector3(0, 0.875, 0))
	_figure = HauntedUnder.statue(self, "mourner_weep", "haunted_under_carved", Vector3.ZERO, _body)
	_lily = HauntedUnder.lily(_body, Vector3(0.12, 1.25, 0.5), -1.2)
	_take = handle("Take the lily", Vector3(0.3, 0.24, 0.35), Vector3(0.13, 1.27, 0.5), _on_taken, _body)
	set_pose("weep")
	var timer := Timer.new()
	timer.wait_time = 1.4
	timer.autostart = true
	timer.timeout.connect(_consider)
	add_child(timer)


func set_pose(now: String) -> void:
	pose = now
	_figure.mesh = HauntedUnder.sculpted("mourner_" + now)
	_lily.visible = now == "give"
	_take.enabled = now == "give"
	_take.collision_layer = Interactable.LAYER if now == "give" else 0


## Where she is now, on the ground of the crypt.
func standing_at() -> Vector3:
	return _body.global_position


func _consider() -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.player() == null or _is_seen(house, _body.global_transform):
		return
	var here := house.player_place() == String(house.place_of(global_position + Vector3.UP * 0.2))
	if not here or has_given:
		if stands >= 0 or pose != "weep":
			_go(-1, "weep")
		has_given = has_given and here
		return
	if house.is_at_peace(): # She is done weeping.
		if stands >= 0 or pose != "wait":
			_go(-1, "wait")
		return
	var player := house.player().global_position
	var now := _flat(_body.global_position - player)
	if now < ARRIVED:
		if pose != "give":
			_go(stands, "give")
		return
	var best := stands
	for i: int in spots.size():
		var away := _flat(_place(i) - player)
		if i != stands and away > POLITE and away < now - 0.6 and (best == stands or away > _flat(_place(best) - player)):
			if not _is_seen(house, Transform3D(Basis.IDENTITY, _place(i))):
				best = i # The farthest that is still nearer: one step at a time.
	if best != stands:
		_go(best, "wait")


func _go(to: int, how: String) -> void:
	if to != stands:
		sound("haunted_under_stone", _body.position, -16.0, 0.7)
	stands = to
	_body.position = HOME if to < 0 else to_local(_place(to))
	var house := HauntedHouse.of(self)
	if to < 0:
		_body.rotation.y = 0.0
	else:
		var way := house.player().global_position - _body.global_position
		_body.global_rotation.y = atan2(way.x, way.z)
	set_pose(how)


func _on_taken(player: Player) -> void:
	has_given = true
	_lily.visible = false
	_take.enabled = false
	_take.collision_layer = 0
	Hands.of(player).take(HauntedUnder.lily_to_hold())
	Captions.say(self, "The stone hand is warm where the stem was.")
	fact("haunted_mourner")


func _place(i: int) -> Vector3:
	return Vector3(spots[i][0], global_position.y, spots[i][1])


func _is_seen(house: HauntedHouse, at: Transform3D) -> bool:
	for point: Vector3 in [Vector3(0, 1.6, 0.1), Vector3(0, 0.6, 0.2), Vector3(0.75, 1.5, -0.4), Vector3(-0.75, 1.5, -0.4)]:
		if house.is_watched(at * point):
			return true
	return false


func _flat(way: Vector3) -> float:
	return Vector2(way.x, way.z).length()
