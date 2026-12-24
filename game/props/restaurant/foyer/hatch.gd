class_name RestFoyerHatch
extends Prop
## The counter of Madame Rose. She takes whatever the player carries and gives a ticket for
## it. What was checked goes with the player from floor to floor, unseen, so it is always
## here to be fetched. +Z is the guests' side.

const SAFE := ^"PersonneCloakroom"
const BELL := Vector3(0.42, 1.03, 0.06)
const NUMBER := 9

## What the player left, as it is called, or "".
var checked := ""
var flower_taken := false

var _voice: Voice
var _dome: Node3D
var _counter: Interactable
var _flower: Node3D
var _spoken := 0


func _ready() -> void:
	remember()
	_take_away_the_pane()
	words("Cloakroom", 0.17, Vector3(0, 2.68, 0.135), Color("b08a45"), "script")
	var plate := pivot(BELL)
	cylinder(0.045, 0.008, Vector3(0, 0.004, 0), "rest_wood_loose", plate)
	_dome = pivot(Vector3(0, 0.01, 0), plate)
	lathe([Vector2(0.038, 0), Vector2(0.037, 0.01), Vector2(0.03, 0.025), Vector2(0.016, 0.033), Vector2(0, 0.036)], Vector3.ZERO, "#c9c8c2 r0.22 m0.95", _dome)
	cylinder(0.005, 0.016, Vector3(0, 0.042, 0), "#c9c8c2 r0.22 m0.95", _dome)
	_voice = Voice.add_to(self, Vector3(-0.3, 1.5, -0.8), -2.0)
	handle("Ring for Madame Rose", Vector3(0.14, 0.11, 0.14), BELL + Vector3(0, 0.05, 0), func(_player: Player) -> void: ring())
	_counter = handle("", Vector3(0.62, 0.3, 0.5), Vector3(-0.1, 1.18, -0.08), _use)
	_flower = pivot(Vector3(0.16, 1.034, 0.1))
	_flower.rotation = Vector3(0, 0.6, 0)
	draw_flower(_flower)
	HotelPaper.every(self, 0.3, _name_it)
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"coats":
				_name_it()
				await get_tree().create_timer(5.0, false).timeout
				_voice.speak("restaurant_foyer/rose_done"))
	FloorManager.when_complete(_show_kept)
	_name_it()
	Blocks.light_from_probes(self)


## The generator puts a pane in every window, and this one is a way through for coats.
func _take_away_the_pane() -> void:
	FloorManager.when_complete(func() -> void:
		var floor_root := get_parent().get_parent()
		for part_: Node in floor_root.find_children("HatchGlass*", "", true, false):
			if part_ is CollisionShape3D:
				(part_ as CollisionShape3D).set_deferred(&"disabled", true)
			elif part_ is Node3D:
				(part_ as Node3D).hide()
		for part_: Node in floor_root.find_children("HatchFrame*", "", true, false):
			(part_ as Node3D).hide())


func capture() -> Dictionary:
	return {"checked": checked, "flower": flower_taken}


func restore(state: Dictionary) -> void:
	checked = String(state.get("checked", ""))
	flower_taken = bool(state.get("flower", false))
	_name_it()
	_show_kept()


## Where checked things wait: with the player, out of sight.
func _safe(make := false) -> Node3D:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return null
	var found := player.get_node_or_null(SAFE) as Node3D
	if found == null and make:
		found = Node3D.new()
		found.name = String(SAFE)
		found.visible = false
		found.process_mode = Node.PROCESS_MODE_DISABLED
		player.add_child(found)
	return found


func kept() -> Held:
	var safe := _safe()
	return safe.get_child(0) as Held if safe != null and safe.get_child_count() > 0 else null


func ring() -> void:
	sound("desk_bell", BELL, -6.0, 1.12)
	var tap := create_tween()
	tap.tween_property(_dome, "scale:y", 0.88, 0.04)
	tap.tween_property(_dome, "scale:y", 1.0, 0.12)
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.tell(&"bell", {"at": "cloakroom"})
	if _voice.is_speaking():
		return
	_spoken += 1
	if _spoken == 1:
		_voice.speak("restaurant_foyer/rose_ring")
	else:
		Captions.say(self, ["A hanger clicks somewhere in the furs.", "\"One moment, dear.\" It is always the same moment.", "The rail turns a little, by itself, and thinks better of it."][_spoken % 3])


func _name_it() -> void:
	var held := Hands.carried(self) if HotelPaper.is_near(self, 3.0) else null
	var restaurant := Personne.of(self)
	var flower := restaurant != null and bool(restaurant.memory.get("coats", false)) and not flower_taken
	_flower.visible = flower
	if flower and held == null:
		_counter.prompt = "Take the carnation"
	elif not checked.is_empty() and (held == null or String(held.id) == "cloak_ticket"):
		_counter.prompt = "Hand over the ticket" if held != null else "Ask for your " + checked.to_lower()
	elif held != null and checked.is_empty() and String(held.id) != "cloak_ticket":
		_counter.prompt = "Check the " + held.title.to_lower()
	else:
		_counter.prompt = "Call Madame Rose"


func _use(player: Player) -> void:
	_name_it()
	var hands := Hands.of(player)
	var held := hands.item
	if _counter.prompt.begins_with("Take"):
		flower_taken = true
		hands.take(carnation())
		sound("hotel_letter_land", Vector3(0, 1.1, 0), -10.0)
	elif _counter.prompt.begins_with("Check"):
		checked = held.title
		hands.give()
		for old: Node in _safe(true).get_children():
			old.queue_free()
		_safe().add_child(held)
		sound("hotel_coat", Vector3(0, 1.2, -0.3), -8.0)
		hands.take(ticket())
		_voice.speak("restaurant_foyer/rose_check")
		_show_kept()
	elif not checked.is_empty() and (held == null or String(held.id) == "cloak_ticket"):
		if held != null:
			hands.discard()
		var mine := kept()
		if mine == null:
			Captions.say(self, "\"Your %s? You fetched it already, dear. You were very polite.\"" % checked.to_lower(), 5.0)
		else:
			_safe().remove_child(mine)
			hands.take(mine)
			Captions.say(self, "\"Your %s. I aired it.\"" % checked.to_lower())
		checked = ""
		sound("hotel_coat", Vector3(0, 1.2, -0.3), -8.0, 1.1)
		_show_kept()
	else:
		ring()
	_name_it()


## A likeness of it hangs on hook 9, where Madame Rose can see it.
func _show_kept() -> void:
	var pegs := get_tree().get_first_node_in_group(RestFoyerPegs.GROUP) as RestFoyerPegs
	if pegs == null:
		return
	var mine := kept() if not checked.is_empty() else null
	if mine == null:
		pegs.keep(null)
		return
	var likeness := mine.duplicate(0) as Node3D
	likeness.set_script(null)
	likeness.transform = Transform3D(Basis.IDENTITY, Vector3(0, -mine.size.y / 2.0, 0))
	pegs.keep(likeness)


static func ticket() -> Held:
	var made := Held.new(&"cloak_ticket", "Cloakroom ticket", Vector3(0.05, 0.01, 0.09))
	Blocks.add_mesh(made, "Paper", Blocks.box_mesh(Vector3(0.05, 0.0012, 0.09), "#d8a24a r0.8"), Vector3(0, 0.001, 0))
	for line: Array in [["PERSONNE", 0.009, -0.033, "deco"], [str(NUMBER), 0.05, 0.0, "deco"], ["Keep this. Keep yourself.", 0.0055, 0.035, "serif_italic"]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Lettering.font(line[3])
		label.font_size = 64
		label.pixel_size = float(line[1]) / 64.0
		label.outline_size = 0
		label.modulate = Color("3a2010")
		label.position = Vector3(0, 0.0022, line[2])
		label.rotation.x = -PI / 2.0
		made.add_child(label)
	made.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.2, 0)), Vector3(0.17, -0.17, -0.36))
	return made


static func carnation() -> Held:
	var made := Held.new(&"carnation", "Carnation", Vector3(0.05, 0.05, 0.16))
	draw_flower(made)
	made.verb = "Smell it"
	made.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.3, 0)), Vector3(0.16, -0.2, -0.4))
	made.on_use = func(player: Player) -> void: Captions.say(player, "Cloves, and a coat you never owned.")
	return made


static func draw_flower(parent: Node3D) -> void:
	Blocks.add_mesh(parent, "Stem", Shapes.tube(PackedVector3Array([Vector3(0, 0.012, 0.08), Vector3(0.006, 0.012, 0.02), Vector3(0, 0.016, -0.05)]), 0.0025, Blocks.material("#3f6a38 r0.7"), 6), Vector3.ZERO)
	for i: int in 12:
		var petal := Blocks.add_mesh(parent, "Petal%d" % i, Shapes.sphere(Vector3(0.026, 0.02, 0.006), Blocks.material("#b01c34 r0.8" if i % 3 > 0 else "#d03a4c r0.8"), 8), Vector3(cos(i * 2.4) * 0.011, 0.017 + sin(i * 2.4) * 0.011, -0.06 - (i % 4) * 0.004))
		petal.rotation = Vector3(i * 0.5, i * 0.7, i * 2.4)
