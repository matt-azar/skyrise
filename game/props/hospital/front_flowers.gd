class_name HospitalFrontFlowers
extends Prop
## The flower counter. Take stems from the buckets one at a time, and tie them with
## a ribbon from the roll. Nobody is at the till, and nothing costs anything.

const ORDER: Array[String] = ["delphinium", "rose", "daisy", "tulip", "carnation", "fern"]
const STEMS := 5

var _spool: Node3D


func _ready() -> void:
	var made := BowlingAssembly.new()
	for i: int in ORDER.size():
		var high := i < 3
		var at := Vector3(-0.7 + (i % 3) * 0.7, 0.74 if high else 0.32, -1.0 if high else -0.86)
		if not high:
			at.x += 0.02
		made.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.1, 0.2), Vector2(0.106, 0.205), Vector2(0.098, 0.2), Vector2(0.074, 0.02), Vector2(0, 0.02)], at, HospitalFront.ENAMEL, Vector3.ZERO, 22)
		made.lathe([Vector2(0.0995, 0), Vector2(0.1045, 0.004), Vector2(0.1055, 0.012)], at + Vector3(0, 0.186, 0), HospitalFront.COBALT, Vector3.ZERO, 22)
		made.cylinder(0.093, 0.002, at + Vector3(0, 0.15, 0), "#3a4a52 r0.05", Vector3.ZERO, 20)
		made.rounded(Vector3(0.13, 0.04, 0.004), 0.0015, at + Vector3(0, 0.08, 0.098), HospitalFront.PAPER, Vector3(-7, 0, 0))
		made.text(ORDER[i].to_upper(), 0.02, at + Vector3(0, 0.0735, 0.1015), "#17307f r0.8", "sign", Vector3(-7, 0, 0))
		var bunch := pivot(at + Vector3(0, 0.02, 0))
		var many: Array[String] = []
		many.resize(STEMS)
		many.fill(ORDER[i])
		HospitalFrontBouquet.arrange(many, bunch, 0.42)
		var kind := ORDER[i]
		var name: String = HospitalFrontBouquet.KINDS[kind].title
		handle("Take a " + name, Vector3(0.36, 0.42, 0.22), at + Vector3(0, 0.27, 0.02), func(player: Player) -> void: pick(player, kind))
	made.text("TAKE WHAT YOU NEED", 0.055, Vector3(0, 0.68, 0.641), HospitalFront.COBALT, "sign")
	# The till that is never used, scissors and brown paper
	made.rounded(Vector3(0.24, 0.13, 0.2), 0.02, Vector3(-0.3, 1.005, 0.3), HospitalFront.COBALT)
	made.rounded(Vector3(0.2, 0.1, 0.03), 0.01, Vector3(-0.3, 1.1, 0.24), HospitalFront.STEEL)
	made.text("NO CHARGE", 0.032, Vector3(-0.3, 1.087, 0.2565), "#1d1a18 r0.4", "sign")
	made.cylinder(0.035, 0.5, Vector3(0.05, 0.98, 0.17), "#b08a58 r0.9", Vector3(0, 0, 90), 18)
	made.box(Vector3(0.5, 0.001, 0.2), Vector3(0.05, 0.9445, 0.26), "#b08a58 r0.9")
	for side: float in [-1.0, 1.0]:
		made.cylinder(0.045, 0.012, Vector3(0.05 + side * 0.27, 0.985, 0.17), HospitalFront.STEEL, Vector3(0, 0, 90), 16)
		made.tube([Vector3(0.09, 0.949, 0.33), Vector3(0.09 + side * 0.012, 0.949, 0.37), Vector3(0.09 + side * 0.022, 0.949, 0.4), Vector3(0.09 + side * 0.006, 0.949, 0.41), Vector3(0.09 + side * 0.006, 0.949, 0.38)], 0.003, HospitalFront.BLACK, 6)
		made.box(Vector3(0.008, 0.002, 0.08), Vector3(0.09 + side * 0.004, 0.949, 0.29), HospitalFront.STEEL, Vector3(0, side * 4.0, 0))
	part(made.build(), Vector3.ZERO)
	_spool = pivot(Vector3(0.44, 0.985, 0.3))
	made = BowlingAssembly.new()
	for i: int in 4:
		made.cylinder(0.034, 0.026, Vector3(-0.045 + i * 0.03, 0, 0), HospitalFrontBouquet.RIBBONS[i], Vector3(0, 0, 90), 18)
	made.cylinder(0.007, 0.17, Vector3.ZERO, HospitalFront.STEEL, Vector3(0, 0, 90), 10)
	HospitalFront.still(_spool, made)
	var stand := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		stand.rounded(Vector3(0.008, 0.06, 0.05), 0.003, Vector3(0.44 + side * 0.08, 0.97, 0.3), HospitalFront.STEEL)
	HospitalFront.still(self, stand)
	handle("Tie a ribbon", Vector3(0.2, 0.12, 0.14), Vector3(0.44, 0.99, 0.32), tie)
	handle("Put the flowers back", Vector3(0.34, 0.2, 0.24), Vector3(-0.3, 1.04, 0.3), _put_back)


func pick(player: Player, kind: String) -> void:
	var hands := Hands.of(player)
	sound("greenhouse_snip", Vector3(0, 1.0, -0.8), -9.0, randf_range(0.95, 1.1))
	if hands.item == null or hands.item.id != HospitalFrontBouquet.ID:
		hands.take(HospitalFrontBouquet.make({"stems": [kind]}))
		return
	var stems: Array = hands.item.data.stems
	if stems.size() >= HospitalFrontBouquet.MOST:
		Captions.say(self, "That is a whole garden. Find somebody to give it to.")
		return
	stems.append(kind)
	HospitalFrontBouquet.refresh(hands.item)
	hands.describe()
	if stems.size() == 9 and "daisy" in stems and stems.count("daisy") == 9:
		Captions.say(self, "Nine daisies. They come out the way you'd like.")


func tie(player: Player) -> void:
	var held := Hands.of(player).item
	if held == null or held.id != HospitalFrontBouquet.ID:
		Captions.say(self, "Ribbon, in four colors. It wants something to go round.")
		return
	held.data.ribbon = (int(held.data.ribbon) + 1) % HospitalFrontBouquet.RIBBONS.size()
	HospitalFrontBouquet.refresh(held)
	sound("rustle", _spool.position, -9.0, 1.2)
	create_tween().tween_property(_spool, "rotation:x", _spool.rotation.x + 4.0, 0.5).set_trans(Tween.TRANS_SINE)
	Captions.say(self, "Brown paper, and a %s bow." % HospitalFrontBouquet.RIBBON_NAMES[int(held.data.ribbon)])


func _put_back(player: Player) -> void:
	var held := Hands.of(player).item
	if held == null or held.id != HospitalFrontBouquet.ID:
		sound("clink", Vector3(-0.3, 1.05, 0.3), -12.0, 0.8)
		Captions.say(self, "The drawer is empty, and always has been. No charge.")
		return
	Hands.of(player).discard()
	sound("greenhouse_leaves", Vector3(0, 0.9, -0.6), -10.0)
	Captions.say(self, "Back in the water, none the worse.")
