class_name LabFrontBoard
extends Prop
## The airlock's board: a lamp for each stamp, and the visitor's card below it.
## Its origin is the middle of its back.

const DARK := "#5a4a30 r0.35"
const LIT := "#ffc35a r0.3 g2.2"
const CLEAR := "#7dffa0 r0.3 g2.2"

var lamps: Array[MeshInstance3D] = []

var _big: MeshInstance3D
var _card: LabFrontCard
var _slot: Interactable


func _ready() -> void:
	var size := LabFrontKit.size_of("board")
	part(LabFrontKit.picture("board"), Vector3(0, 0, 0.061))
	var rims: Array = []
	for i: int in SecretLab.STAMPS.size():
		var at := Vector3(size.x * 0.36, size.y * (0.5 - 0.2 - i * 0.077), 0.062)
		rims.append([Shapes.lathe(PackedVector2Array([Vector2(0.021, 0), Vector2(0.021, 0.006), Vector2(0.016, 0.009), Vector2(0.015, 0.004)]), Blocks.material("#b9bcbd r0.3 m0.9"), 16), LabFrontKit.at(at.x, at.y, at.z, Vector3(PI / 2.0, 0, 0))])
		lamps.append(part(Shapes.sphere(Vector3(0.03, 0.03, 0.022), Blocks.material(DARK), 12), at + Vector3(0, 0, 0.004)))
		lamps[i].visibility_range_end = 0.0
	var big := Vector3(size.x * 0.27, size.y * (0.5 - 0.885), 0.064)
	rims.append([Shapes.lathe(PackedVector2Array([Vector2(0.038, 0), Vector2(0.038, 0.008), Vector2(0.031, 0.012), Vector2(0.03, 0.004)]), Blocks.material("#b9bcbd r0.3 m0.9"), 20), LabFrontKit.at(big.x, big.y, big.z, Vector3(PI / 2.0, 0, 0))])
	_big = part(Shapes.sphere(Vector3(0.06, 0.06, 0.036), Blocks.material(DARK), 16), big + Vector3(0, 0, 0.004))
	var ledge := Vector3(-size.x * 0.26, size.y * (0.5 - 0.915), 0.07)
	rims.append([Blocks.rounded_mesh(Vector3(0.135, 0.012, 0.03), 0.004, "#b9bcbd r0.35 m0.8"), LabFrontKit.at(ledge.x, ledge.y - 0.04, ledge.z)])
	part(LabFrontKit.join(rims), Vector3.ZERO)
	_card = LabFrontCard.new()
	_card.position = ledge
	_card.rotation.x = -0.08
	add_child(_card)
	_slot = handle("Take the clearance card", Vector3(0.18, 0.12, 0.08), ledge, _on_card)
	handle("Read the board", Vector3(0.7, 0.66, 0.06), Vector3(0, 0.1, 0.06), func(_player: Player) -> void: _read())
	var clock := Timer.new()
	clock.wait_time = 0.4
	clock.autostart = true
	clock.timeout.connect(_watch_hands)
	add_child(clock)
	FloorManager.when_complete(_join)


func _join() -> void:
	var lab := SecretLab.of(self)
	if lab == null:
		return
	lab.stamped.connect(func(_id: String) -> void:
		show_stamps()
		sound("lab_front_button", Vector3.ZERO, -10.0))
	lab.restored.connect(show_stamps)
	show_stamps()


func show_stamps() -> void:
	var lab := SecretLab.of(self)
	var ids := SecretLab.STAMPS.keys()
	for i: int in lamps.size():
		lamps[i].set_surface_override_material(0, Blocks.material(LIT if lab.has_stamp(ids[i]) else DARK))
	_big.set_surface_override_material(0, Blocks.material(CLEAR if lab.is_cleared() else DARK))


func _read() -> void:
	var lab := SecretLab.of(self)
	var done: Array = lab.stamps() if lab != null else []
	if done.is_empty():
		Captions.say(self, "No lamps are lit yet. Nobody minds.")
	else:
		Captions.say(self, "The last entry says: %s" % SecretLab.STAMPS[done[-1]])


func _on_card(player: Player) -> void:
	if Hands.has(self, LabFrontCard.ID):
		Hands.of(player).discard()
		_card.show()
	else:
		Hands.of(player).take(LabFrontCard.held())
		_card.hide()
	sound("card", _slot.position, -8.0)
	_watch_hands()


## A card dropped somewhere finds its way back, as far as anybody can tell.
func _watch_hands() -> void:
	if not LabFrontKit.is_near(self, 9.0):
		return
	var carries := Hands.has(self, LabFrontCard.ID)
	_card.visible = not carries
	_slot.prompt = "Put the card back" if carries else "Take the clearance card"
