class_name FinaleGate
extends Prop
## A way from one level of the finale to the next, or back. The player walks through it
## toward -Z, and comes out of the one that leads back, facing +Z. The way on is shut
## until the level's act is done.
##
## A level can hide this in something else: set `bare` to leave out the stone, or call
## `go()` from a script, such as a ride that ends in the level below.

@export var leads_to := 0
@export var stone := "stone_dark"
## Only the place, without posts or a slab.
@export var bare := false

const WIDE := 1.4
const TALL := 2.4
const DEEP := 1.4

var _slab: Node3D
var _solid: CollisionShape3D
var _was_out := false # The player has stood in front, so they mean to go in.


func _ready() -> void:
	add_to_group(&"finale_gates")
	if not bare:
		_build()
	var finale := Finale.of(self)
	finale.news.connect(func(what: StringName) -> void:
		if what == &"act_done":
			_open(true))
	_open(false)


## Whether this goes on, rather than back.
func is_way_on() -> bool:
	var order := Finale.levels()
	return order.find(leads_to) > order.find(FloorManager.containing(self).level)


func is_open() -> bool:
	return not is_way_on() or Finale.act_is_done(FloorManager.containing(self).level)


func go() -> void:
	Finale.of(self).cross(leads_to)


## Puts a player who comes through in front.
func receive(player: Player) -> void:
	_was_out = false
	player.place(to_global(Vector3(0, 0.03, 1.1)), global_rotation.y + PI, 0.0)


func _physics_process(_delta: float) -> void:
	var finale := Finale.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or finale.crossing or not is_open():
		return
	var at := to_local(player.global_position)
	if at.z > 0.2:
		_was_out = true
	elif _was_out and at.z < -0.35 and at.z > -DEEP and absf(at.x) < WIDE / 2.0 and absf(at.y) < 1.5:
		_was_out = false
		go()


func _build() -> void:
	var dark := "#030303 r1.0"
	for side: float in [-1.0, 1.0]:
		Blocks.add_box(self, "Post", Vector3(0.3, TALL + 0.3, DEEP), Vector3(side * (WIDE / 2.0 + 0.15), (TALL + 0.3) / 2.0, -DEEP / 2.0), stone)
	Blocks.add_box(self, "Lintel", Vector3(WIDE, 0.3, DEEP), Vector3(0, TALL + 0.15, -DEEP / 2.0), stone)
	Blocks.add_box(self, "Back", Vector3(WIDE, TALL, 0.1), Vector3(0, TALL / 2.0, -DEEP + 0.05), dark)
	if not is_way_on():
		return
	_slab = pivot(Vector3(0, TALL / 2.0, -0.12))
	part(Blocks.box_mesh(Vector3(WIDE, TALL, 0.16), stone), Vector3.ZERO, _slab)
	_solid = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDE, TALL, 0.16)
	_solid.shape = shape
	_solid.position = _slab.position
	add_child(_solid)


func _open(slowly: bool) -> void:
	if _slab == null or not is_open():
		return
	_solid.disabled = true
	if slowly:
		sound("doors_rattle", Vector3(0, 1, 0), -10.0, 0.5)
		create_tween().tween_property(_slab, "position:y", -TALL / 2.0 - 0.02, 1.6).set_trans(Tween.TRANS_QUAD)
	else:
		_slab.position.y = -TALL / 2.0 - 0.02
