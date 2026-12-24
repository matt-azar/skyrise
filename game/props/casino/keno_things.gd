extends Prop
## The small things of the race book. `what` says which one this is: the ticket spike, the
## radio, the pencil cup, a racing form or the losing tickets on the floor.

const LOSERS: Array[String] = [
	"\"5 to win, Sunday Hat.\" On the back: \"She looked at me.\"",
	"\"2 to show, Slow Waltz.\" It has been folded eight times, once for each race.",
	"\"100 to win, Hob's Fuse, two laps.\" On the back, a sum that ends in zero.",
	"A keno ticket with one number marked: 62. Somebody has gone round it again and again.",
	"\"5 to win, number 8.\" The clerk's stamp says NO SUCH HORSE. The ticket was sold anyway.",
	"\"10 to place, Tall Story.\" Fourth, by a nose. The nose has been drawn on.",
]
const WORDS: Array[String] = ["radio_1", "radio_2", "radio_3"]

@export var what := "spike"
@export var count := 6 ## Losing tickets.

var _turn := 0
var _on := false
var _voice: Voice
var _dial: MeshInstance3D
var _form: CasinoKenoReading
var _spiked := 0
var _papers: Node3D


func _ready() -> void:
	match what:
		"spike":
			_papers = pivot(Vector3.ZERO)
			_spiked = 7
			_fill_spike()
			handle("Use the ticket spike", Vector3(0.16, 0.26, 0.16), Vector3(0, 0.12, 0), _spike)
			remember()
		"radio":
			_dial = box(Vector3(0.09, 0.05, 0.004), Vector3(0.075, 0.125, 0.076), "#5a4524 r0.4")
			_voice = Voice.add_to(self, Vector3(-0.05, 0.1, 0.08), -3.0)
			_voice.said.connect(func(_id: String) -> void:
				if _on:
					get_tree().create_timer(1.6, false).timeout.connect(_talk))
			handle("Switch the radio on", Vector3(0.34, 0.24, 0.18), Vector3(0, 0.1, 0), func(_player: Player) -> void: _switch())
		"pencils":
			for i: int in 5:
				var turn := i * 1.3
				tube([Vector3(cos(turn) * 0.012, 0.012, sin(turn) * 0.012), Vector3(cos(turn) * 0.034, 0.125, sin(turn) * 0.034)], 0.0036, ["#c8452f r0.5", "#2fa39b r0.5", "#d9a441 r0.5"][i % 3])
			handle("Take a pencil", Vector3(0.1, 0.16, 0.1), Vector3(0, 0.08, 0), _take_pencil)
		"form":
			FloorManager.when_complete(_open_form)
		"litter":
			_scatter()


func capture() -> Dictionary:
	return {"spiked": _spiked}


func restore(state: Dictionary) -> void:
	if what == "spike":
		_spiked = int(state.get("spiked", 7))
		_fill_spike()


func _fill_spike() -> void:
	for old: Node in _papers.get_children():
		old.queue_free()
	for i: int in mini(_spiked, 16):
		box(Vector3(0.06, 0.001, 0.1), Vector3(0, 0.03 + i * 0.009, 0), ["#e9b9a0 r0.8", "#b7d8c8 r0.8", "#ecd793 r0.8"][i % 3], _papers).rotation = Vector3(0.08 * sin(i * 2.0), i * 1.9, 0.07 * cos(i * 3.0))


func _spike(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and held.id == &"casino_keno_tote":
		Hands.of(player).discard()
		_spiked += 1
		_fill_spike()
		sound("paper_bin", Vector3(0, 0.1, 0), -6.0, 1.3)
		Captions.say(self, "Spiked. If it was a winner, the window still knows.", 3.0)
		return
	sound("page", Vector3(0, 0.1, 0), -14.0)
	Captions.say(self, LOSERS[_turn % LOSERS.size()], 5.0)
	_turn += 1


func _switch() -> void:
	_on = not _on
	sound("click", Vector3(0, 0.1, 0.08), -10.0)
	_dial.mesh = Blocks.box_mesh(Vector3(0.09, 0.05, 0.004), "#ffc56a g1.6" if _on else "#5a4524 r0.4")
	if _on:
		_talk()
	else:
		_voice.quiet()


func _talk() -> void:
	if _on and is_inside_tree():
		if not CasinoKenoKit.is_near(self, 10.0):
			_switch()
			return
		_voice.speak("casino_keno/" + WORDS[_turn % WORDS.size()])
		_turn += 1


func _take_pencil(player: Player) -> void:
	var held := Held.new(&"casino_keno_pencil", "Betting pencil", Vector3(0.02, 0.02, 0.1))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.35, 0)), Vector3(0.17, -0.17, -0.38))
	held.mass = 0.01
	held.verb = "Work it out"
	var stick := MeshInstance3D.new()
	stick.mesh = Shapes.tube(PackedVector3Array([Vector3(0, 0.006, -0.045), Vector3(0, 0.006, 0.045)]), 0.0036, Blocks.material("#2fa39b r0.5"), 6)
	held.add_child(stick)
	held.on_use = func(by: Player) -> void: # Does the sum from form that anybody could do.
		var derby := CasinoKenoDerby.find(by)
		if derby == null:
			return
		sound("suburb_pencil", Vector3.ZERO, -10.0)
		var best := 0
		for i: int in derby.form.size():
			if _sum(derby.form[i]) < _sum(derby.form[best]):
				best = i
		Captions.say(by, "On your cuff: the last five derbies favor %s. That says nothing about this morning." % CasinoKenoDerby.NAMES[best], 5.0)
	Hands.of(player).take(held)
	sound("suburb_pencil", Vector3(0, 0.1, 0), -16.0, 1.3)


static func _sum(places: Array) -> int:
	return places.reduce(func(sum: int, place: int) -> int: return sum + place, 0)


func _open_form() -> void:
	var wire := CasinoKenoWire.find(self)
	if wire == null:
		return
	_form = CasinoKenoReading.create("form_" + String(name).to_snake_case(), wire.write_form)
	add_child(_form)
	_form.began.connect(_form.refresh)


func _scatter() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 77 + count
	for i: int in count:
		var at := Vector3(luck.randf_range(-0.9, 0.9), 0.02, luck.randf_range(-0.55, 0.55))
		var scrap := rounded(Vector3(0.05, 0.035, 0.045), 0.012, at, ["#e9b9a0 r0.9", "#b7d8c8 r0.9", "#ecd793 r0.9"][i % 3])
		scrap.rotation = Vector3(luck.randf() * 3.0, luck.randf() * 3.0, luck.randf() * 3.0)
		handle("Unfold a ticket", Vector3(0.16, 0.14, 0.16), at + Vector3(0, 0.03, 0), func(_player: Player) -> void:
			sound("paper_crumple", at, -8.0, 1.2)
			Captions.say(self, LOSERS[(i + count) % LOSERS.size()], 5.0))
