class_name HauntedDig
extends HauntedProp
## Soft earth in the coal cellar. A few shovelfuls down is a tin box that Miss
## Merrow buried where nobody afraid of dirt would look.

const SPADEFULS := 5

var dug := 0
var is_open := false

var _soil: Array[MeshInstance3D] = []
var _box: Node3D
var _lid: Node3D
var _handle: Interactable
var _latch: Interactable
var _offer: Document
var _aside: MeshInstance3D


func _ready() -> void:
	remember()
	for i: int in SPADEFULS:
		var a := i * 2.2
		_soil.append(part(HauntedShapes.sphere(Vector3(0.62, 0.24, 0.5), Blocks.material("haunted_earth"), 12), Vector3(cos(a) * 0.2 * minf(i, 1), 0.02 + 0.012 * i, sin(a) * 0.16 * minf(i, 1))))
	_aside = part(HauntedShapes.sphere(Vector3(0.8, 0.4, 0.6), Blocks.material("haunted_earth"), 14), Vector3(0.78, -0.05, -0.12))
	box(Vector3(0.72, 0.004, 0.56), Vector3(0, 0.008, 0), "#0c0908 r1")
	_box = pivot(Vector3(0, 0.012, 0))
	for wall: Array in [[Vector3(0.46, 0.13, 0.01), Vector3(0, 0.065, 0.15)], [Vector3(0.46, 0.13, 0.01), Vector3(0, 0.065, -0.15)], [Vector3(0.01, 0.13, 0.3), Vector3(0.23, 0.065, 0)], [Vector3(0.01, 0.13, 0.3), Vector3(-0.23, 0.065, 0)], [Vector3(0.46, 0.01, 0.3), Vector3(0, 0.005, 0)]]:
		box(wall[0], wall[1], "#3c4a44 r0.45 m0.5", _box)
	_lid = pivot(Vector3(0, 0.13, -0.155), _box)
	rounded(Vector3(0.48, 0.03, 0.32), 0.008, Vector3(0, 0.015, 0.155), "#46564e r0.45 m0.5", _lid)
	HauntedUnder.stencil(self, "moth", Vector2(0.15, 0.15), Vector3(0, 0.032, 0.155), Color("c2a05a"), _lid).rotation.x = -PI / 2.0
	_handle = handle("", Vector3(0.9, 0.3, 0.8), Vector3(0, 0.12, 0), _on_dug)
	_latch = handle("Open the tin box", Vector3(0.5, 0.18, 0.34), Vector3(0, 0.1, 0), func(_by: Player) -> void: open(), _box)
	_show()


func _process(_delta: float) -> void:
	if dug < SPADEFULS:
		_handle.prompt = "Dig" if HauntedShovel.held_by(self) != null else "Soft earth. It wants a shovel"


func capture() -> Variant:
	return {"dug": dug, "open": is_open}


func restore(state: Variant) -> void:
	dug = int(state.dug)
	is_open = state.open
	_show()


func open() -> void:
	is_open = true
	sound("cupboard_open", Vector3.ZERO, -6.0, 0.8)
	_show()
	fact("haunted_buried_offer")


func _on_dug(_player: Player) -> void:
	var spade := HauntedShovel.held_by(self)
	if spade == null:
		Captions.say(self, "Somebody has patted this flat with a small hand.")
		return
	dug += 1
	spade.fill("earth")
	sound("haunted_under_shovel", Vector3.ZERO, -6.0, 0.7)
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		if is_instance_valid(spade):
			spade.fill(""))
	if dug == SPADEFULS:
		sound("haunted_under_lid_knock", Vector3.ZERO, -8.0, 1.6)
	_show()


func _show() -> void:
	for i: int in SPADEFULS:
		_soil[i].visible = i < SPADEFULS - dug
	_aside.visible = dug > 0
	_aside.scale = Vector3.ONE * (0.4 + 0.12 * dug)
	_box.visible = dug >= SPADEFULS - 1
	var is_done := dug >= SPADEFULS
	_handle.enabled = not is_done
	_handle.collision_layer = 0 if is_done else Interactable.LAYER
	_latch.enabled = is_done and not is_open
	_latch.collision_layer = Interactable.LAYER if _latch.enabled else 0
	_lid.rotation.x = -1.8 if is_open else 0.0
	if is_open and _offer == null:
		_offer = Document.new()
		_offer.name = "Offer"
		_offer.text = "haunted_under/offer"
		_offer.position = Vector3(0, 0.05, 0)
		_offer.rotation.y = 0.12
		add_child(_offer)
