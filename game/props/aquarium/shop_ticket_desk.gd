extends Prop
## The curved ticket desk: a till, tickets on a roll, a clock that stamps them
## and the visitors' book.

const FIRST_TICKET := 4112
const TOP := 1.03
const MIDDLE := -2.3 # Where the desk's curve is centered, along z.

var _taken := 0
var _strip: Node3D
var _roll: Node3D
var _lever: Node3D


func _ready() -> void:
	remember()
	ShopKit.shut_till(self)
	_build_roll()
	_build_clock()
	var till := _spot(-23.0, 2.3)
	handle("Ring the till", Vector3(0.42, 0.56, 0.4), till.origin + Vector3(0, 0.3, 0), func(_player: Player) -> void:
		ShopKit.ring_till(self)
		Captions.say(self, "0.00. Today is free."))
	var book := (load("res://game/props/document.gd") as GDScript).new() as Node3D
	book.set(&"text", ShopKit.SHOP + "visitors")
	book.transform = _spot(13.5, 2.33) * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))
	add_child(book)
	var cover := rounded(Vector3(0.4, 0.018, 0.29), 0.006, _spot(13.5, 2.33).origin + Vector3(0, 0.009, 0), "aq_shop_leather")
	cover.rotation.y = deg_to_rad(13.5)


## A place on the desk top, so many degrees around its curve.
func _spot(degrees: float, radius: float) -> Transform3D:
	var angle := deg_to_rad(degrees)
	return Transform3D(Basis(Vector3.UP, angle), Vector3(sin(angle) * radius, TOP, MIDDLE + cos(angle) * radius))


func _build_roll() -> void:
	var stand := pivot(Vector3.ZERO)
	stand.transform = _spot(-9.0, 2.34)
	var mesh := ShopMesh.new()
	var brass := Color("c8924a")
	mesh.block(Vector3(0.13, 0.012, 0.2), Vector3(0, 0.006, 0), brass)
	for side: float in [-1.0, 1.0]:
		mesh.cut(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.018, 0.13), Vector2(-0.018, 0.13)]), 0.006, ShopKit.place(Vector3(side * 0.055, 0.01, -0.03), Vector3(0, PI / 2.0, 0)), brass)
	mesh.rod([Vector3(-0.07, 0.115, -0.03), Vector3(0.07, 0.115, -0.03)], 0.007, brass, 10)
	mesh.block(Vector3(0.11, 0.05, 0.008), Vector3(0, 0.035, 0.085), brass) # The bar tickets tear against.
	part(mesh.commit(ShopMesh.finish(0.28, 1.0)), Vector3.ZERO, stand)
	_roll = pivot(Vector3(0, 0.115, -0.03), stand)
	var roll := ShopMesh.new()
	roll.turned([Vector2(0.02, -0.044), Vector2(0.085, -0.044), Vector2(0.085, 0.044), Vector2(0.02, 0.044)], Vector3.ZERO, Color("f0c678"), 28, Vector3(0, 0, PI / 2.0))
	for i: int in 7:
		var angle := TAU * i / 7.0
		roll.block(Vector3(0.09, 0.0015, 0.0015), Vector3(0, sin(angle) * 0.085, cos(angle) * 0.085), Color("a07a40"))
	part(roll.commit(ShopMesh.finish(0.8)), Vector3.ZERO, _roll)
	_strip = pivot(Vector3.ZERO, stand)
	var strip := ShopMesh.new()
	strip.limb([Vector3(0, 0.115, 0.055), Vector3(0, 0.08, 0.075), Vector3(0, 0.064, 0.1), Vector3(0, 0.05, 0.14)], [Vector2(0.044, 0.0008), Vector2(0.044, 0.0008), Vector2(0.044, 0.0008), Vector2(0.044, 0.0008)] as Array[Vector2], Color("f0c678"), 4, Vector3.RIGHT)
	part(strip.commit(ShopMesh.finish(0.8)), Vector3.ZERO, _strip)
	handle("Take a ticket", Vector3(0.16, 0.24, 0.3), Vector3(0, 0.12, 0.01), _take, stand)


func _take(player: Player) -> void:
	_taken += 1
	sound("aquarium_tear", _spot(-9.0, 2.34).origin, -4.0)
	var turn := create_tween()
	turn.tween_property(_roll, "rotation:x", _roll.rotation.x + 0.7, 0.3)
	_strip.scale.z = 0.4
	turn.parallel().tween_property(_strip, "scale:z", 1.0, 0.3)
	Hands.of(player).take(ShopTicket.new(FIRST_TICKET + _taken))


func _build_clock() -> void:
	var stand := pivot(Vector3.ZERO)
	stand.transform = _spot(2.0, 2.3)
	var mesh := ShopMesh.new()
	var green := Color("1d4a44")
	mesh.add(Blocks.rounded_mesh(Vector3(0.17, 0.09, 0.2), 0.02, "trim"), ShopKit.place(Vector3(0, 0.045, 0)), green)
	mesh.add(Blocks.rounded_mesh(Vector3(0.17, 0.15, 0.1), 0.03, "trim"), ShopKit.place(Vector3(0, 0.155, -0.045)), green)
	mesh.add(Blocks.rounded_mesh(Vector3(0.12, 0.06, 0.1), 0.02, "trim"), ShopKit.place(Vector3(0, 0.155, 0.03)), green)
	mesh.block(Vector3(0.13, 0.003, 0.09), Vector3(0, 0.0915, 0.05), Color("101c1a"))
	part(mesh.commit(ShopMesh.finish(0.35, 0.2)), Vector3.ZERO, stand)
	var paper := ShopPrint.paper(0.35)
	var face := ShopKit.sheet(Vector2(0.086, 0.086), paper)
	face.position = Vector3(0, 0.166, 0.0815)
	face.scale = Vector3(0.62, 0.62, 1)
	stand.add_child(face)
	ShopPrint.onto(paper, ShopPrint.page(Vector2(128, 128), Color("efe8d2"), func(on: Control) -> void:
		for i: int in 12:
			var way := Vector2.from_angle(TAU * i / 12.0)
			on.draw_line(Vector2(64, 64) + way * 46, Vector2(64, 64) + way * 56, Color("1c2a2a"), 5.0)
		on.draw_line(Vector2(64, 64), Vector2(64, 24), Color("1c2a2a"), 5.0)
		on.draw_line(Vector2(64, 64), Vector2(92, 76), Color("1c2a2a"), 7.0)), self)
	_lever = pivot(Vector3(0.095, 0.15, -0.04), stand)
	var arm := ShopMesh.new()
	arm.rod([Vector3(0, 0, 0), Vector3(0.012, 0.02, 0.05), Vector3(0.012, 0.03, 0.12)], 0.006, Color("c8924a"), 8)
	arm.ball(Vector3.ONE * 0.026, Vector3(0.012, 0.032, 0.125), Color("c8924a"))
	part(arm.commit(ShopMesh.finish(0.28, 1.0)), Vector3.ZERO, _lever)
	handle("Stamp a ticket", Vector3(0.22, 0.24, 0.24), Vector3(0, 0.12, 0), _stamp, stand)


func _stamp(player: Player) -> void:
	sound("aquarium_stamp", _spot(2.0, 2.3).origin, -2.0)
	var pull := create_tween()
	pull.tween_property(_lever, "rotation:x", 0.7, 0.09)
	pull.tween_property(_lever, "rotation:x", 0.0, 0.25)
	var ticket := Hands.of(player).item as ShopTicket
	if ticket == null:
		Captions.say(self, "It stamps the desk. It has done that before.")
		return
	var now := Time.get_time_dict_from_system()
	var hour := int(now.hour)
	ticket.data.stamp = "VISIT %d\n%d:%02d %s" % [ShopKit.visit(self), (hour + 11) % 12 + 1, int(now.minute), "AM" if hour < 12 else "PM"]
	ticket.show_page()
	Captions.say(self, "Visit %d." % ShopKit.visit(self))


func capture() -> Variant:
	return _taken


func restore(state: Variant) -> void:
	_taken = int(state)
