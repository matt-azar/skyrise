class_name RestDiningSeven
extends Prop
## Table seven, for one. Nobody dines here every night, and does so whenever the
## player looks away: the napkin, the bread, the wine, and at last a coin and a note.

const TOP := 0.76
const EVERY := 100.0 # Seconds between two small changes, so that one is seldom noticed.
const GLASS_AT := Vector3(0.205, TOP, 0.14)
const BELL_AT := Vector3(0.355, TOP, 0.07) # To the right of the glass, or it hides the bell from the chair.
const SERVED := Vector3(0, TOP + 0.008, 0.27)
const LAID := 0
const NAPKIN := 1
const BREAD := 2
const HALF := 3
const EMPTY := 4
const PAID := 5

## How far nobody has come with dinner, from LAID to PAID.
var stage := LAID
var napkin := "lily"
var wine := 1.0
var wine_name := ""
var crumbs := false
var rung := 0
var place: RestPlace

var _napkin: MeshInstance3D
var _wine: MeshInstance3D
var _bread: Array[Node3D] = []
var _coin: Node3D
var _note: Document
var _crumbs: Node3D
var _glass: Interactable
var _sweep: Interactable
var _button: Node3D
var _waiting := false


func _ready() -> void:
	remember()
	place = RestPlace.add_to(self, "Place", SERVED)
	place.eaten.connect(func(_data: Dictionary, _by_player: bool) -> void:
		crumbs = true
		_show())
	_napkin = part(RestDiningCloth.napkin(napkin), Vector3(-0.27, TOP, 0.17))
	handle("The napkin", Vector3(0.12, 0.14, 0.12), Vector3(-0.27, TOP + 0.07, 0.17), _use_napkin)
	_wine = lathe([Vector2(0, 0.0), Vector2(0.008, 0.002), Vector2(0.021, 0.014), Vector2(0.0265, 0.026), Vector2(0.026, 0.036), Vector2(0, 0.036)], GLASS_AT + Vector3.UP * 0.067, "#5a1022 r0.05 a0.92")
	_glass = handle("", Vector3(0.08, 0.16, 0.08), GLASS_AT + Vector3.UP * 0.08, _use_glass)
	_build_bread()
	_build_bell()
	await FloorManager.breathe(self)
	var card := RestDiningMenu.new()
	card.text = "restaurant_dining/menu"
	card.lying = false
	card.position = Vector3(-0.2, TOP + 0.086, -0.17)
	card.rotation = Vector3(-0.22, 0.35, 0)
	add_child(card)
	box(Vector3(0.03, 0.09, 0.05), Vector3(-0.21, TOP + 0.04, -0.205), "#b08a45 r0.34 m0.85").rotation.y = 0.35
	var name_card := _paper("reserved", Vector3(0.02, TOP + 0.043, -0.33), false)
	name_card.rotation = Vector3(-0.3, PI, 0)
	_note = _paper("thanks", Vector3(-0.1, TOP + 0.003, 0.02), true)
	_note.rotation.y = 0.25
	_coin = cylinder(0.012, 0.002, Vector3(-0.02, TOP + 0.004, 0.03), "#d8b24a r0.3 m0.9")
	_crumbs = pivot(Vector3(0, TOP, 0.1))
	for i: int in 16:
		ball(0.0028 + 0.001 * (i % 3), Vector3(cos(i * 2.4) * 0.028 * sqrt(i), 0.002, sin(i * 2.4) * 0.013 * sqrt(i)), "#c08a4c r0.8", _crumbs)
	_sweep = handle("Sweep up the crumbs", Vector3(0.2, 0.02, 0.09), Vector3(0, TOP + 0.01, 0.09), _use_crumbs)
	Blocks.light_from_probes(self)
	var clock := Timer.new()
	clock.wait_time = EVERY
	clock.autostart = true
	clock.timeout.connect(_dine)
	add_child(clock)
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"star":
				_celebrate()
			elif what == &"wine":
				wine = 1.0
				wine_name = String(about.get("name", ""))
				_show())
	_show()


func _paper(id: String, at: Vector3, lying: bool) -> Document:
	var made := Document.new()
	made.text = "restaurant_dining/" + id
	made.lying = lying
	made.position = at
	add_child(made)
	return made


func _build_bread() -> void:
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.07, 0.008), Vector2(0.071, 0.01), Vector2(0.045, 0.004), Vector2(0, 0.003)], Vector3(-0.31, TOP, 0.02), RestDish.PLATE)
	for i: int in 2: # Two halves that make a roll.
		var half := part(Shapes.sphere(Vector3(0.04, 0.04, 0.052), Blocks.material("#b5793a r0.7"), 12), Vector3(-0.324 + 0.028 * i, TOP + 0.02, 0.02))
		_bread.append(half)


func _build_bell() -> void:
	var at := BELL_AT
	lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.043, 0.006), Vector2(0.03, 0.012), Vector2(0, 0.012)], at, "#6b3a22 r0.4")
	lathe([Vector2(0.036, 0.012), Vector2(0.035, 0.024), Vector2(0.024, 0.038), Vector2(0.008, 0.044), Vector2(0, 0.0445)], at, "#c9c8c2 r0.22 m0.95")
	_button = cylinder(0.006, 0.012, at + Vector3.UP * 0.05, "#b08a45 r0.34 m0.85")
	handle("Ring for service", Vector3(0.1, 0.08, 0.1), at + Vector3.UP * 0.04, func(_player: Player) -> void: ring())


func capture() -> Variant:
	return {"stage": stage, "napkin": napkin, "wine": wine, "wine_name": wine_name, "crumbs": crumbs, "rung": rung}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	stage = clampi(int(saved.get("stage", LAID)), LAID, PAID)
	napkin = String(saved.get("napkin", napkin))
	if not RestDiningCloth.NAMES.has(napkin):
		napkin = "lily"
	wine = float(saved.get("wine", 1.0))
	wine_name = String(saved.get("wine_name", ""))
	crumbs = bool(saved.get("crumbs", false))
	rung = int(saved.get("rung", 0))
	_show()


# --- What the player does


func ring() -> void:
	sound("restaurant_dining_bell", BELL_AT, -4.0)
	var press := create_tween()
	press.tween_property(_button, "position:y", TOP + 0.045, 0.05)
	press.tween_property(_button, "position:y", TOP + 0.05, 0.12)
	rung += 1
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.tell(&"bell", {"at": "dining"})
	var line := "bell_%d" % ((rung - 1) % 3 + 1)
	await get_tree().create_timer(1.6, false).timeout
	RestDiningTube.answer(self, line)


func _use_napkin(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, "napkin"):
		var brought := String(hands.item.data.kind)
		hands.discard()
		hands.take(RestDiningCloth.held(napkin))
		napkin = brought
		stage = LAID if stage == NAPKIN else stage
		Captions.say(self, "%s. It suits the table." % RestDiningCloth.NAMES[napkin])
	elif stage >= NAPKIN and stage < PAID:
		Captions.say(self, "Unfolded. Best left alone.")
		return
	else:
		Captions.say(self, "%s. Folded for the guest." % RestDiningCloth.NAMES[napkin])
		return
	sound("restaurant_dining_cloth", _napkin.position, -10.0)
	_show()


func _use_glass(player: Player) -> void:
	var hands := Hands.of(player)
	var held := hands.item
	if held != null and (String(held.id).begins_with("dining_wine") or String(held.id).begins_with("wine")):
		if wine > 0.95:
			Captions.say(self, "It is full.")
			return
		wine = 1.0
		wine_name = held.title
		sound("hotel_pour", GLASS_AT, -8.0)
	elif wine > 0.1:
		wine = maxf(wine - 0.5, 0.0)
		sound("hotel_clink", GLASS_AT, -20.0, 1.2)
		Captions.say(self, "%sA good one." % (wine_name + ". " if not wine_name.is_empty() else ""))
	else:
		Captions.say(self, "Empty. There is a bottle on ice behind you.")
	_show()


func _use_crumbs(_player: Player) -> void:
	if not Hands.has(self, "crumb_scraper"):
		Captions.say(self, "Not with your hand. There is a silver scraper on the little table.")
		return
	crumbs = false
	sound("restaurant_dining_scrape", Vector3(0, TOP, 0.1), -6.0)
	Captions.say(self, "Six short strokes, toward yourself.")
	_show()


# --- What nobody does


func _dine() -> void:
	var restaurant := Personne.of(self)
	if _waiting or restaurant == null or place.is_full():
		return
	_waiting = true
	restaurant.when_unseen(self, Vector3(0, TOP, 0.1), func() -> void:
		_waiting = false
		advance())


func advance() -> void:
	stage = (stage + 1) % (PAID + 1)
	match stage:
		LAID:
			wine = 1.0
			crumbs = false
			napkin = RestDiningCloth.NAMES.keys().pick_random()
		HALF:
			wine = minf(wine, 0.5)
		EMPTY:
			wine = 0.0
			crumbs = true
	_show()


func _celebrate() -> void:
	stage = PAID
	_show()
	await get_tree().create_timer(5.0, false).timeout
	RestDiningTube.answer(self, "star")


func _show() -> void:
	if _sweep == null: # Still being built.
		return
	_napkin.mesh = RestDiningCloth.napkin("loose" if stage >= NAPKIN and stage < PAID else napkin)
	_napkin.scale = Vector3.ONE * (0.62 if stage >= NAPKIN and stage < PAID else 1.0)
	_wine.visible = wine > 0.02
	_wine.scale = Vector3(lerpf(0.62, 1.0, wine), maxf(wine, 0.05), lerpf(0.62, 1.0, wine))
	_glass.prompt = "Taste the wine" if wine > 0.1 else "The glass, empty"
	_bread[1].visible = stage < BREAD
	_bread[0].rotation.z = 0.9 if stage >= BREAD else 0.0
	_coin.visible = stage == PAID
	var thanked := stage == PAID and Personne.of(self) != null and Personne.of(self).has_star()
	_note.visible = thanked
	_note.collision_layer = Interactable.LAYER if thanked else 0
	_crumbs.visible = crumbs
	_sweep.collision_layer = Interactable.LAYER if crumbs else 0
