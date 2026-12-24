class_name HospitalFrontPost
extends Prop
## The basket for the ward. Flowers and cards left here go up on the morning round,
## and thank-you notes come back when nobody is looking.

const WAIT := 20.0

var _stems: Node3D
var _note: HospitalFrontSheet
var _until := -1.0
var _sending := false


func _ready() -> void:
	_stems = pivot(Vector3(0, 0.05, 0.04))
	_stems.rotation = Vector3(-1.25, 0.3, 0)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.17, 0.07, 0.003), 0.001, Vector3(0, 0.085, 0.158), HospitalFront.PAPER, Vector3(-4, 0, 0))
	made.text("FOR THE WARD", 0.021, Vector3(0, 0.086, 0.1605), HospitalFront.COBALT, "sign", Vector3(-4, 0, 0))
	made.text("goes up on the next round", 0.0175, Vector3(0, 0.062, 0.1625), "#25356b r0.9", "serif_italic", Vector3(-4, 0, 0))
	HospitalFront.still(self, made)
	handle("Leave something for the ward", Vector3(0.42, 0.24, 0.3), Vector3(0, 0.12, 0), _use)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_tick)
	add_child(timer)
	timer.start()
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.restored.connect(_show)
			_show())


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var held := hands.item
	var card := card_of(held)
	var is_bouquet := held != null and held.id == HospitalFrontBouquet.ID
	if held == null or not (is_bouquet or not card.is_empty()):
		Captions.say(self, "Flowers and cards. It goes round at five, so they have a while.")
		return
	var kept := HospitalFront.memory(self)
	if kept.has("front_post") and _until >= 0.0:
		_send()
	var to := String(card.get("to", ""))
	kept["front_post"] = {"to": to, "stems": held.data.stems if is_bouquet else [], "ribbon": held.data.get("ribbon", -1)}
	hands.discard()
	sound("rustle", Vector3(0, 0.1, 0), -8.0)
	Captions.say(self, "For %s." % Hospital.patient(to).name if not to.is_empty() else "No card. They will go to whoever is awake.")
	_until = WAIT
	_show()


## Who a card or a bouquet is for, as {"to", "design", "words"}, or {}.
static func card_of(held: Held) -> Dictionary:
	return held.data.get("card", {}) if held != null else {}


func _tick() -> void:
	if _until < 0.0 or _sending:
		return
	_until -= 1.0
	var hospital := Hospital.of(self)
	if _until <= 0.0 and hospital != null:
		_sending = true
		hospital.when_unseen(self, Vector3(0, 0.15, 0), _send)


## The basket goes round, and a note comes back.
func _send() -> void:
	_sending = false
	_until = -1.0
	var kept := HospitalFront.memory(self)
	var post: Dictionary = kept.get("front_post", {})
	if post.is_empty():
		return
	kept.erase("front_post")
	var to := String(post.get("to", ""))
	if to.is_empty():
		to = "ivy" # Whoever is awake.
	kept["front_thanks"] = to
	var hospital := Hospital.of(self)
	if hospital != null:
		var bed := int(Hospital.patient(to).get("bed", 0))
		hospital.remark("Sent %s to bed %d." % ["flowers" if not (post.stems as Array).is_empty() else "a card", bed])
		hospital.tell(&"front_flowers", {"bed": bed, "stems": post.stems, "ribbon": post.get("ribbon", -1)})
	_show()


func _show() -> void:
	for old: Node in _stems.get_children():
		_stems.remove_child(old)
		old.queue_free()
	var kept := HospitalFront.memory(self)
	var post: Dictionary = kept.get("front_post", {})
	if not post.is_empty():
		if _until < 0.0:
			_until = WAIT
		if (post.stems as Array).is_empty():
			var envelope := BowlingAssembly.new()
			envelope.rounded(Vector3(0.13, 0.18, 0.004), 0.0015, Vector3(0, 0.05, 0), HospitalFront.PAPER)
			HospitalFront.still(_stems, envelope)
		else:
			HospitalFrontBouquet.arrange(post.stems, _stems, 0.2, Vector3(0, -0.14, 0))
	var from := String(kept.get("front_thanks", ""))
	if from.is_empty():
		return
	var words := {"name": "thank-you note", "style": "note", "paper": "e9e0c8", "size": [0.14, 0.1], "pages": [[{"hand": HospitalFront.data().thanks[from], "points": 58}]]}
	if _note == null:
		_note = HospitalFrontSheet.new()
		_note.name = "Note"
		_note.written = words
		_note.position = Vector3(0.0, 0.006, 0.225)
		_note.rotation.y = -0.12
		add_child(_note)
	else:
		_note.rewrite(words)
