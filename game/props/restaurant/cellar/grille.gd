class_name RestCellarGrille
extends Prop
## A niche behind a locked iron grille, with one very old bottle for M. Personne. The key
## hangs in the office clock. Once the third star has come, somebody has had a glass.

const KEY := "cellar_key"
const SHELF := 0.92

var open := false
var had := false ## Somebody was here.

var _hinge: Node3D
var _gate: Interactable
var _bottle: Node3D
var _look: Interactable
var _wax: MeshInstance3D
var _glass: RestCellarGlass
var _tag: Document


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(-0.4, SHELF - 0.1, 0.2))
	var iron := "#1e1f21 r0.5 m0.6"
	tube([Vector3(0.01, 0, 0), Vector3(0.79, 0, 0), Vector3(0.79, 0.98, 0), Vector3(0.01, 0.98, 0), Vector3(0.01, 0, 0)] as Array[Vector3], 0.012, iron, _hinge)
	for i: int in 6:
		var x := 0.12 + i * 0.112
		tube([Vector3(x, 0, 0), Vector3(x + 0.03 * sin(i * 1.3), 0.3, 0.0), Vector3(x - 0.02 * sin(i * 1.3), 0.7, 0), Vector3(x, 0.98, 0)] as Array[Vector3], 0.007, iron, _hinge)
	for side: float in [-1.0, 1.0]: # Two whips of iron that cross.
		var curl: Array[Vector3] = []
		for i: int in 15:
			var t := i / 14.0
			curl.append(Vector3(0.4 + side * (0.36 - 0.5 * t + 0.16 * sin(t * PI * 1.5)), 0.08 + t * 0.8, 0.012))
		tube(curl, 0.008, "#b08a45 r0.34 m0.85", _hinge)
	rounded(Vector3(0.09, 0.13, 0.03), 0.008, Vector3(0.74, 0.46, 0.01), iron, _hinge)
	cylinder(0.008, 0.004, Vector3(0.74, 0.47, 0.027), "#0a0a0a r1", _hinge).rotation.x = PI / 2.0
	_gate = handle("", Vector3(0.8, 0.98, 0.06), Vector3(0.4, 0.49, 0.0), _try, _hinge)
	_bottle = pivot(Vector3(-0.04, SHELF + 0.015, 0.02))
	RestCellarThings.bottle(_bottle, "#2c3320 r0.7", "#b9a878 r0.98", "")
	RestCellarThings.turned(_bottle, [Vector2(0.0145, 0.235), Vector2(0.019, 0.24), Vector2(0.0175, 0.296), Vector2(0, 0.302)], "#33201c r0.8")
	_wax = RestCellarThings.turned(_bottle, [Vector2(0, 0.296), Vector2(0.021, 0.297), Vector2(0.022, 0.305), Vector2(0.017, 0.318), Vector2(0, 0.321)], "#6e1a1c r0.35")
	_glass = RestCellarGlass.new("wine")
	_glass.position = Vector3(0.16, SHELF + 0.012, 0.06)
	add_child(_glass)
	_glass.fill(0.05, Color("6a2016"))
	_look = handle("Lift the old bottle", Vector3(0.12, 0.34, 0.12), Vector3(0, 0.17, 0), _lift, _bottle)
	_tag = Document.new()
	_tag.name = "Tag"
	_tag.text = "restaurant_cellar/bottle_tag"
	_tag.position = Vector3(0.2, SHELF + 0.014, -0.06)
	_tag.rotation.y = 0.2
	add_child(_tag)
	_show(true)
	var home := Personne.of(self)
	if home != null:
		home.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"star":
				_visit())
		FloorManager.when_complete(func() -> void:
			if home.has_star():
				_visit())


## Somebody comes, once nobody is looking.
func _visit() -> void:
	var home := Personne.of(self)
	if had or home == null:
		return
	home.when_unseen(self, Vector3(0, SHELF + 0.2, 0.05), func() -> void:
		had = true
		_show(true))


func _try(player: Player) -> void:
	if not open and not Hands.has(self, KEY):
		sound("hotel_locked", _hinge.position + Vector3(0.7, 0.45, 0), -6.0)
		Captions.say(self, "Locked. Behind it, one bottle and a tag: “for M. Personne, when he comes.”")
		return
	if not open and not had:
		RestCellarLucien.say(self, "grille")
	if not open and Hands.has(self, KEY):
		sound("hotel_unlock", _hinge.position + Vector3(0.7, 0.45, 0), -4.0)
		Hands.of(player).discard()
	open = not open
	sound("deep_gate", _hinge.position, -12.0, 1.3)
	_show()


func _lift(_player: Player) -> void:
	if _bottle.position.y > SHELF + 0.02:
		return
	sound("hotel_clink", _bottle.position, -16.0, 0.6)
	Captions.say(self, "Lighter than last year. The wax is broken, neatly. There is a drop in the glass." if had else "Older than the house. The wax is whole. The level is lower than the tag says.")
	var home := _bottle.position
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_bottle, ^"position", home + Vector3(0, 0.09, 0.05), 0.5)
	tween.parallel().tween_property(_bottle, ^"rotation:x", 0.2, 0.5)
	tween.tween_interval(2.2)
	tween.tween_property(_bottle, ^"position", home, 0.5)
	tween.parallel().tween_property(_bottle, ^"rotation:x", 0.0, 0.5)


func _show(instant := false) -> void:
	_gate.prompt = "Close the grille" if open else "Open the grille"
	_look.collision_layer = Interactable.LAYER if open else 0
	_tag.collision_layer = Interactable.LAYER if open else 0
	_wax.visible = not had
	_glass.visible = had
	var turn := -1.9 if open else 0.0
	if instant:
		_hinge.rotation.y = turn
	else:
		create_tween().tween_property(_hinge, ^"rotation:y", turn, 0.9).set_trans(Tween.TRANS_SINE)


func capture() -> Dictionary:
	return {"open": open, "had": had}


func restore(state: Dictionary) -> void:
	open = bool(state.get("open", false))
	had = bool(state.get("had", false))
	_show(true)
