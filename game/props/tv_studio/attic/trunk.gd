extends Prop
## A painted trunk whose lid lifts. Inside are the hats the children wore on the
## show. The player can take one out, and wear it as far as anybody can tell.

@export var tint := "#2f6f73 r0.7"
@export var hats := true

var is_open := false

var _lid: Node3D
var _handle: Interactable
var _hat: Interactable


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.46, -0.24))
	var arch: Array[Vector2] = []
	for i: int in 13:
		var angle := PI * i / 12.0
		arch.append(Vector2(cos(angle) * 0.24, sin(angle) * 0.13))
	AtticKit.cut(_lid, arch, 0.9, Vector3(0, 0, 0.24), tint, Vector3(0, PI / 2.0, 0))
	for x: float in [-0.36, 0.0, 0.36]:
		var band: Array[Vector2] = []
		for point: Vector2 in arch:
			band.append(point * 1.03)
		AtticKit.cut(_lid, band, 0.045, Vector3(x, 0, 0.24), "#c79a3a r0.6", Vector3(0, PI / 2.0, 0))
	AtticKit.rounded(_lid, Vector3(0.07, 0.09, 0.02), 0.006, Vector3(0, -0.015, 0.487), AtticKit.BRASS)
	AtticKit.fuse(_lid)
	if hats:
		for i: int in 3:
			_paper_hat(self, i).position = Vector3(-0.25 + i * 0.25, 0.3, 0.02 * i)
		_hat = handle("Take a paper hat", Vector3(0.8, 0.12, 0.4), Vector3(0, 0.4, 0), _give)
	_handle = handle("", Vector3(0.92, 0.5, 0.1), Vector3(0, 0.36, 0.26), func(_by: Player) -> void: _swing(not is_open))
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the trunk" if now else "Open the trunk"
	if _hat != null:
		_hat.enabled = now
	if instant:
		_lid.rotation.x = -1.8 if now else 0.0
		return
	sound("tv_attic_creak" if now else "tv_attic_box_shut", Vector3(0, 0.5, 0), -8.0, 0.8)
	create_tween().tween_property(_lid, "rotation:x", -1.8 if now else 0.0, 0.6).set_trans(Tween.TRANS_SINE)


static func _paper_hat(parent: Node3D, number: int) -> Node3D:
	var hat := Node3D.new()
	parent.add_child(hat)
	var tints := [AtticKit.ORANGE, AtticKit.MUSTARD, AtticKit.CREAM]
	AtticKit.lathe(hat, [Vector2(0.09, 0), Vector2(0.0, 0.2)], Vector3.ZERO, tints[number % 3], Vector3.ZERO, 20)
	AtticKit.ball(hat, Vector3.ONE * 0.035, Vector3(0, 0.2, 0), AtticKit.CREAM, Vector3.ZERO, 10)
	AtticKit.cut(hat, AtticKit.star(0.03), 0.004, Vector3(0, 0.07, 0.062), AtticKit.TEAL, Vector3(-0.42, 0, 0))
	AtticKit.fuse(hat)
	return hat


func _give(player: Player) -> void:
	var held := Held.new(&"paper_hat", "Paper hat", Vector3(0.18, 0.2, 0.18))
	_paper_hat(held, randi() % 3)
	held.verb = "Put it on"
	held.on_use = func(by: Player) -> void:
		Hands.of(by).discard()
		Sounds.play(by.camera, "page", Vector3.UP * 0.2, -8.0)
		Captions.say(by, "It fits. There is a name inside, but you can't read it from in here.", 5.0)
	Hands.of(player).take(held)
