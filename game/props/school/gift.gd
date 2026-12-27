class_name SchoolGift
extends Prop
## What Dana and Theo left for Marisol beside her chair in Room 27: a shoebox with a
## card and a star lamp in it. The lamp is the player's to keep, and the box has it
## again whenever it is nowhere to be found.
##
## Once its stars have been seen in this room, two more chairs stand beside hers and a
## drawing hangs by the door. Both come only while nobody can see their places.

const CAN := Vector3(-0.09, 0.012, 0.0)
const CARD := Vector3(0.085, 0.052, 0.0)
const LID_ON := Vector3(0, 0.134, 0)
const LID_OFF := Vector3(0.02, 0.012, -0.29)
## The two chairs and the drawing, from the box.
const CHAIRS: Array[Vector3] = [Vector3(0.45, 0, 0.46), Vector3(-1.9, 0, 0.46)]
const TURNS: Array[float] = [0.16, -0.2]
const SHELLS: Array[String] = ["ChairTeal", "ChairYellow"]
const DRAWING := Vector3(-2.45, 1.5, 4.09)
const ROOM := AABB(Vector3(-4.4, -0.3, -2.9), Vector3(7.2, 4.2, 7.2))
const TICK := 0.25
const UNSEEN := 2.5 ## Seconds that nobody has looked.

var opened := false
var lit := false ## The stars have been in this room.
var together := false

var _lid: MeshInstance3D
var _open: Interactable
var _can: Node3D
var _take: Interactable
var _card: Document
var _unseen := 0.0
var _wait := 0.0


func _ready() -> void:
	remember()
	part(SchoolKit.shape("gift/gift", "Box"), Vector3.ZERO)
	_lid = part(SchoolKit.shape("gift/gift", "Lid"), LID_ON)
	words("Marisol", 0.052, Vector3(-0.045, 0.0385, 0.0), Color("26262b"), "hand", _lid).rotation = Vector3(-PI / 2.0, 0.05, 0)
	_open = handle("Open the box", Vector3(0.38, 0.19, 0.26), Vector3(0, 0.09, 0), func(_player: Player) -> void: open())
	_can = pivot(CAN)
	SchoolStarLamp.dress(_can)
	_can.rotation.y = 0.5
	_take = handle("Take the star lamp", Vector3(0.13, 0.17, 0.13), CAN + Vector3(0, 0.09, 0), func(player: Player) -> void: _swap(player))
	_show()


func capture() -> Variant:
	return {"opened": opened, "lit": lit}


func restore(state: Variant) -> void:
	opened = bool(state.opened)
	lit = bool(state.lit)
	if lit: # Nobody was here to see.
		_come()
	_show()


func open() -> void:
	if opened:
		return
	opened = true
	sound("school_fold", LID_ON, -4.0, 0.8)
	fact("school_gift")
	_show()
	_lid.transform = Transform3D(Basis.IDENTITY, LID_ON)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_lid, "position", LID_ON + Vector3(0, 0.12, -0.05), 0.35)
	move.tween_property(_lid, "position", LID_OFF + Vector3(0, 0.05, 0), 0.4)
	move.parallel().tween_property(_lid, "rotation", Vector3(0, 0.12, 0), 0.4)
	move.tween_property(_lid, "position", LID_OFF - Vector3(0, 0.012, 0), 0.12)


## For pictures: 1 is the open box, 2 the stars and 3 what comes afterwards.
func show_stage(stage: int) -> void:
	opened = true
	_show()
	if stage == 2:
		var lamp := SchoolStarLamp.new()
		get_parent().add_child(lamp)
		lamp.global_position = to_global(Vector3(-0.9, 0, 1.3))
		lamp.switch(true)
	elif stage == 3:
		_come()


## True while the lamp is not in the box.
func is_out() -> bool:
	return not get_tree().get_nodes_in_group(SchoolStarLamp.GROUP).filter(func(one: Node) -> bool: return not one.is_queued_for_deletion()).is_empty()


func _swap(player: Player) -> void:
	sound("school_fold", CAN, -12.0)
	if Hands.has(self, "school_star_lamp"):
		Hands.of(player).discard()
	elif not is_out():
		Hands.of(player).take(SchoolStarLamp.new())
		fact("school_star_lamp")
	_show()


func _show() -> void:
	_open.enabled = not opened
	_open.collision_layer = 0 if opened else Interactable.LAYER
	if opened and _card == null:
		_card = Document.new()
		_card.name = "Card"
		_card.text = "school/stars"
		_card.position = CARD
		_card.rotation = Vector3(0, -0.12, 0)
		add_child(_card)
		_lid.position = LID_OFF - Vector3(0, 0.012, 0)
		_lid.rotation = Vector3(0, 0.12, 0)
	_tell_lamp()
	set_process(opened)


## Whether the lamp is in the box, and what can be done about it.
func _tell_lamp() -> void:
	var out := is_out()
	var held := Hands.has(self, "school_star_lamp")
	_can.visible = not out
	_take.prompt = "Put the star lamp back" if held else "Take the star lamp"
	_take.collision_layer = Interactable.LAYER if opened and (held or not out) else 0


func _is_starry() -> bool:
	for node: Node in get_tree().get_nodes_in_group(SchoolStarLamp.GROUP):
		var lamp := node as SchoolStarLamp
		if lamp.is_on and ROOM.has_point(to_local(lamp.global_position)):
			return true
	return false


func _process(delta: float) -> void:
	_wait += delta
	if _wait < TICK:
		return
	_wait = 0.0
	_tell_lamp()
	if not lit and _is_starry():
		lit = true
		fact("school_stars")
	if not lit or together:
		return
	var player := SchoolKit.player(self)
	var clear := player != null and player.seat == null
	for spot: Vector3 in [CHAIRS[0] + Vector3(0, 0.45, 0), CHAIRS[1] + Vector3(0, 0.45, 0), CHAIRS[0] + Vector3(0, 0.85, 0), CHAIRS[1] + Vector3(0, 0.85, 0), DRAWING - Vector3(0, 0, 0.05)]:
		clear = clear and to_global(spot).distance_to(player.global_position + Vector3.UP * 0.8) > 1.1 and not SchoolKit.is_watched(self, to_global(spot))
	_unseen = _unseen + TICK if clear else 0.0
	if _unseen > UNSEEN:
		_come()


func _come() -> void:
	if together:
		return
	together = true
	for i: int in CHAIRS.size():
		var turn := PI + TURNS[i]
		part(SchoolKit.shape("desks/desks", SHELLS[i]), CHAIRS[i]).rotation.y = turn
		Blocks.add_shape(self, "Chair%d" % i, Vector3(0.4, 0.78, 0.38), CHAIRS[i] + Vector3(0, 0.39, 0))
		var seat := Seat.new()
		seat.position = CHAIRS[i] + Vector3(0, SchoolDesks.CUSHION, 0.02)
		seat.rotation.y = turn
		seat.size = Vector3(0.46, 0.9, 0.46)
		add_child(seat)
	var sheet := SchoolPapers.new()
	sheet.name = "Drawing"
	sheet.pictures = ["draw_us"]
	sheet.columns = 1
	sheet.cork = false
	sheet.position = DRAWING
	sheet.rotation.y = PI
	add_child(sheet)
