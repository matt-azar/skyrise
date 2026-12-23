class_name TicketBooth
extends Prop
## The box office. Nobody is in it, and the machine on the sill has only ever
## sold one seat.

const TICKET := &"ticket"
const SILL := Vector3(0, 1.08, 0.79)

var _machine: Interactable
var _slip: Node3D
var _lever: Node3D
var _ready_to_take := false
var _rings := 0
var _bell: Node3D


func _ready() -> void:
	words("BOX OFFICE", 0.19, Vector3(0, 2.62, 0.775), Color(1.0, 0.86, 0.58), "deco").shaded = false
	words("ADMIT ONE", 0.032, Vector3(-0.36, 1.235, 0.899), Color(0.12, 0.06, 0.03), "deco")
	words("BACK IN\nFIVE MINUTES", 0.052, Vector3(0.24, 1.86, 0.722), Color(0.2, 0.05, 0.05), "typed")
	_lever = pivot(Vector3(-0.17, 1.2, 0.83))
	cylinder(0.008, 0.13, Vector3(0, 0.065, 0), "brass", _lever)
	ball(0.022, Vector3(0, 0.14, 0), "#5c1016 r0.3", _lever)
	_slip = pivot(Vector3(-0.36, 1.155, 0.9))
	_slip.add_child(ticket_model())
	_slip.hide()
	_machine = handle("Buy a ticket", Vector3(0.44, 0.34, 0.24), Vector3(-0.33, 1.22, 0.88), _use_machine)
	_bell = pivot(Vector3(0.4, 1.1, 0.88))
	lathe([Vector2(0.045, 0), Vector2(0.044, 0.012), Vector2(0.034, 0.028), Vector2(0.015, 0.037), Vector2(0, 0.039)], Vector3.ZERO, "brass", _bell)
	cylinder(0.006, 0.018, Vector3(0, 0.046, 0), "brass", _bell)
	handle("Ring the bell", Vector3(0.14, 0.12, 0.14), Vector3(0.4, 1.13, 0.88), _ring)
	lamp(Vector3(0, 2.2, -0.05), Color(1.0, 0.72, 0.42), 0.55, 2.6)
	lamp(Vector3(0, 2.5, 1.2), Color(1.0, 0.78, 0.5), 0.35, 2.4)
	Blocks.light_from_probes(self)


func _use_machine(player: Player) -> void:
	if _ready_to_take:
		_ready_to_take = false
		_slip.hide()
		_machine.prompt = "Buy a ticket"
		Hands.of(player).take(ticket())
		return
	if not _machine.enabled:
		return
	_machine.enabled = false
	sound("switch", SILL, -6.0)
	var pull := create_tween()
	pull.tween_property(_lever, "rotation:x", 0.8, 0.14)
	pull.tween_property(_lever, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_BACK)
	sound("printer", SILL, -8.0)
	_slip.show()
	_slip.scale.z = 0.05
	var feed := create_tween()
	feed.tween_property(_slip, "scale:z", 1.0, 1.1)
	feed.tween_callback(func() -> void:
		_ready_to_take = true
		_machine.enabled = true
		_machine.prompt = "Take your ticket")


func _ring(_player: Player) -> void:
	sound("foley_bell", _bell.position, -4.0, 1.25)
	_rings += 1
	if _rings % 3 == 0:
		Captions.say(self, "The stool in the booth is still turning.")


## A ticket lying flat, its top edge toward -z.
static func ticket_model(stub := false) -> Node3D:
	var root := Node3D.new()
	var long := 0.045 if stub else 0.11
	Blocks.add_mesh(root, "Card", Blocks.box_mesh(Vector3(0.062, 0.0012, long), "#e2b98a r0.9"), Vector3(0, 0, long / 2.0))
	if not stub:
		_print(root, "THE HALCYON", 0.0085, 0.013, "deco")
		_print(root, "ADMIT ONE", 0.0062, 0.025, "typed")
		_print(root, "ROW", 0.006, 0.038, "typed", -0.014)
		_print(root, "SEAT", 0.006, 0.038, "typed", 0.014)
	_print(root, "F" if not stub else "F 9", 0.022, 0.054 if not stub else 0.02, "bold", -0.014 if not stub else 0.0)
	if not stub:
		_print(root, "9", 0.022, 0.054, "bold", 0.014)
		_print(root, "- - - - - - - - - -", 0.006, 0.073, "typed")
		_print(root, "TONIGHT ONLY", 0.006, 0.084, "typed")
	_print(root, "000001", 0.0075, 0.098 if not stub else 0.036, "typed")
	return root


static func ticket(stub := false) -> Held:
	var item := Held.new(&"ticket_stub" if stub else TICKET, "Ticket stub" if stub else "Ticket: Row F, Seat 9", Vector3(0.065, 0.01, 0.11))
	item.verb = "Read"
	item.mass = 0.02
	item.on_use = _read.bind(stub)
	item.add_child(ticket_model(stub))
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(66), deg_to_rad(7), 0)), Vector3(0.09, -0.06, -0.26))
	return item


static func _read(player: Player, stub: bool) -> void:
	if stub:
		Captions.say(player, "Row F, seat 9. The other half is in the box.")
	else:
		Captions.say(player, "The Halcyon. Row F, seat 9. Tonight only. It is ticket number one.")


static func _print(root: Node3D, text: String, height: float, down: float, font: String, across := 0.0) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.modulate = Color(0.24, 0.05, 0.05)
	label.outline_size = 0
	label.shaded = true
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.rotation.x = -PI / 2.0
	label.position = Vector3(across, 0.0009, down)
	root.add_child(label)
