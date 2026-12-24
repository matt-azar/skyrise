extends LullBackProp
## The star on the dressing room door, and the card in its brass frame. The names under the
## top card can be lifted, one by one. The last is in pencil.

const NAMES: Array[Array] = [
	["TONIGHT’S STAR", "hand", "5a5a60"],
	["Miss Loretta Vale", "script", "2a2f4a"],
	["The Two Dovers", "deco", "17151a"],
	["Mme. Aurelie", "script", "7a2430"],
	["Opal Teague", "typed", "17151a"],
	["PLEASE KNOCK", "typed", "7a2430"],
	["Tues.", "serif_italic", "2a2f4a"],
]

var top := 0

var _cards: Array[Node3D] = []
var _leaf: Node3D
var _busy := false


func _ready() -> void:
	_leaf = pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	var outline := PackedVector2Array()
	for i: int in 10:
		outline.append(Vector2(sin(TAU * i / 10.0), cos(TAU * i / 10.0)) * (0.16 if i % 2 == 0 else 0.066))
	made.prism(outline, 0.012, Vector3(0, 1.64, 0.006), "#c79a4a r0.28 m0.9")
	for i: int in 5: # A ridge down each point, so it catches the light.
		var a := TAU * i / 5.0
		made.box(Vector3(0.007, 0.15, 0.007), Vector3(sin(a) * 0.075, 1.64 + cos(a) * 0.075, 0.013), "#e2bd74 r0.2 m0.95", Vector3(0, 0, -rad_to_deg(a)))
	for y: float in [1.315, 1.395]:
		made.box(Vector3(0.25, 0.012, 0.012), Vector3(0, y, 0.006), "#c79a4a r0.28 m0.9")
	for x: float in [-0.12, 0.12]:
		made.box(Vector3(0.012, 0.08, 0.012), Vector3(x, 1.355, 0.006), "#c79a4a r0.28 m0.9")
	put(made, _leaf)
	for i: int in NAMES.size():
		var card := pivot(Vector3(0, 1.389, 0.003 + (NAMES.size() - i) * 0.0008), _leaf)
		box(Vector3(0.226, 0.066, 0.0006), Vector3(0, -0.034, 0), ["#efe7d0 r0.9", "#e6dabd r0.9", "#e3d2a4 r0.9"][i % 3], card)
		var label := words(String(NAMES[i][0]), 0.03 if String(NAMES[i][0]).length() < 15 else 0.026, Vector3(0, -0.034, 0.0005), Color(String(NAMES[i][2])), String(NAMES[i][1]), card)
		label.no_depth_test = false
		if i > 0:
			card.hide()
		_cards.append(card)
	handle("Lift the name card", Vector3(0.28, 0.13, 0.05), Vector3(0, 1.355, 0.015), func(_player: Player) -> void: _lift(), _leaf)
	FloorManager.when_complete(_hang)


func _lift() -> void:
	if _busy:
		return
	_busy = true
	sound("page", _leaf.position + Vector3(0, 1.35, 0), -14.0, 1.2)
	if top >= NAMES.size() - 1: # They fall back, all together.
		top = 0
		say("They all fall shut again. On top, in pencil: “Tonight’s star.” No name yet.")
		for i: int in NAMES.size():
			_cards[i].rotation.x = 0.0
			_cards[i].visible = i == 0
	else:
		var gone := _cards[top]
		top += 1
		_cards[top].show()
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(gone, "rotation:x", -2.4, 0.3)
		tween.tween_callback(gone.hide)
		await tween.finished
		say("“%s.”" % NAMES[top][0] if top < NAMES.size() - 1 else "The oldest card, and the cleanest: “Tues.”")
	_busy = false


## Rides on the nearest door's leaf.
func _hang() -> void:
	var best: Door = null
	var floors := FloorManager.containing(self)
	var home: Node = floors.floor_root if floors != null and floors.floor_root != null else owner
	if home != null:
		for node: Node in home.find_children("*", "Door", true, false):
			var far := (node as Door).global_position.distance_to(global_position)
			if far < 0.8 and (best == null or far < best.global_position.distance_to(global_position)):
				best = node as Door
	if best == null:
		return
	var place := best.global_transform.affine_inverse() * _leaf.global_transform
	_leaf.reparent(best.get_child(0) as Node3D, false)
	_leaf.transform = place.translated(Vector3.ZERO)
	_leaf.position = place.origin + Vector3(best.width / 2.0, 0, 0)
	Blocks.light_from_probes(_leaf)
