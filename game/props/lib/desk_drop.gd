class_name LibDeskDrop
extends LibDeskProp
## The brass slot for returned books. Whatever goes in is back on its shelf by the time
## anyone looks.

var _flap: Node3D


func _ready() -> void:
	_flap = pivot(Vector3(0, 0.67, -0.026))
	part(Ironwork.join([[Ironwork.box(Vector3(0.375, 0.125, 0.006), 0.002, "#b8924a r0.35 m0.55"), Vector3(0, -0.0625, 0)], [Ironwork.box(Vector3(0.12, 0.012, 0.014), 0.004, "#8a6a30 r0.35 m0.55"), Vector3(0, -0.108, 0.008)]]), Vector3.ZERO, _flap)
	var cut := words("RETURNS", 0.045, Vector3(0, -0.055, 0.0036), Color("2a2010"), "serif_bold", _flap)
	cut.shaded = true
	words("AT ANY HOUR, FROM ANYONE", 0.017, Vector3(0, 0.402, -0.0325), Color("d9b566"), "serif_bold").shaded = true
	live(_prompt, Vector3(0.46, 0.34, 0.08), Vector3(0, 0.55, -0.02), _use)


func _prompt() -> String:
	var book := carried_book()
	if book != null:
		return "Return " + book.title
	if Hands.has(self, LibDeskLoans.OVERDUE):
		return "The slot is too small for this one"
	return "Lift the flap"


func _use(player: Player) -> void:
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(_flap, "rotation:x", 0.95, 0.16)
	swing.tween_interval(0.25)
	swing.tween_property(_flap, "rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE)
	sound("lib_desk_flap", Vector3(0, 0.6, 0), -5.0, randf_range(0.95, 1.05))
	if Hands.has(self, LibDeskLoans.OVERDUE):
		Captions.say(self, "It won’t go in. Some returns are made over the counter.", 3.5)
		return
	var book := carried_book()
	if book == null:
		Captions.say(self, LibDeskWords.next_of("empty_drop", int(kept().get("drop", 0))), 3.5)
		kept()["drop"] = int(kept().get("drop", 0)) + 1
		return
	var id := book.book_id
	var name_of := book.title
	Hands.of(player).discard()
	sound("lib_desk_slide", Vector3(0, 0.4, -0.2), -4.0, randf_range(0.95, 1.05))
	await get_tree().process_frame
	if LibDeskLoans.end(self, id):
		var count := int(kept().get("returned", 0)) + 1
		kept()["returned"] = count
		Captions.say(self, LibDeskWords.next_of("returned", count - 1) % name_of, 4.0)
	else:
		Captions.say(self, "%s was never out. It goes back all the same." % name_of, 3.5)
