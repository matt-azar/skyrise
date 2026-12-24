class_name DinerYardPaints
extends Prop
## The shelf of sky colors. Mel mixed his own. Each can may be read or taken along,
## and an open one leaves a dab of its night on the test board.

const COLORS: Array[Dictionary] = [
	{"name": "Dusk", "color": "#5a6a9a", "words": "Dusk. Used one summer. People went home early."},
	{"name": "Ten O'Clock", "color": "#26375e", "words": "Ten O'Clock. For the edges, over the trees."},
	{"name": "Midnight No. 4", "color": "#0f1a34", "words": "Midnight No. 4. Numbers one to three were too sad."},
	{"name": "Milky Way", "color": "#b9c3d6", "words": "Milky Way. Thin it until you think it's gone."},
	{"name": "Star White", "color": "#f6f2e2", "words": "Star White. Almost empty."},
	{"name": "Town, Far Off", "color": "#c98a4e", "words": "Town, Far Off. For the glow behind the hill. A teaspoon."},
	{"name": "Moon", "color": "#efe2b4", "words": "Moon. Four coats, and one for the shadow."},
	{"name": "Before Rain", "color": "#3d4a52", "words": "Before Rain. Never opened."},
]
const PLACES: Array[Vector3] = [Vector3(-0.42, 1.27, 0.02), Vector3(-0.14, 1.27, 0.02), Vector3(0.14, 1.27, 0.02), Vector3(0.42, 1.27, 0.02),
	Vector3(-0.42, 0.87, 0.02), Vector3(-0.14, 0.87, 0.02), Vector3(0.14, 0.87, 0.02), Vector3(0.42, 0.87, 0.02)]

var dabs: Array = [] # Which colors are on the board.

var _board: ManagerSheet


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	for i: int in COLORS.size():
		_can(made, PLACES[i], COLORS[i])
		words(String(COLORS[i].name).to_upper(), 0.0155 if String(COLORS[i].name).length() < 12 else 0.0135, PLACES[i] + Vector3(0, 0.085, 0.0865), Color("23262c"), "typed").visibility_range_end = 5.0
		handle("Read the can", Vector3(0.2, 0.24, 0.2), PLACES[i] + Vector3(0, 0.1, 0), func(_by: Player) -> void: read(i)).name = "Can%d" % (i + 1)
	part(made.build(), Vector3.ZERO)
	_board = DinerYard.page(self, Vector2i(640, 260), Vector2(0.96, 0.39), Vector3(0, 1.93, -0.17), Vector3.ZERO, _paint, 0.1)
	Blocks.light_from_probes(self)


static func _can(made: BowlingAssembly, at: Vector3, color: Dictionary) -> void:
	made.lathe([Vector2(0.084, 0), Vector2(0.084, 0.168), Vector2(0.087, 0.172), Vector2(0.087, 0.18), Vector2(0.074, 0.18), Vector2(0.072, 0.174), Vector2(0, 0.174)], at, "#b9bec0 r0.35 m0.8", Vector3.ZERO, 26)
	made.lathe([Vector2(0.0848, 0.025), Vector2(0.0848, 0.145)], at, "#e8dfc6 r0.8", Vector3.ZERO, 26)
	made.lathe([Vector2(0.0851, 0.03), Vector2(0.0851, 0.058)], at, String(color.color) + " r0.6", Vector3.ZERO, 26)
	made.prism(PackedVector2Array([Vector2(-0.018, 0), Vector2(0.016, 0), Vector2(0.012, -0.05), Vector2(0.004, -0.028), Vector2(-0.004, -0.085), Vector2(-0.012, -0.03)]), 0.002, at + Vector3(0.045, 0.17, 0.0765), String(color.color) + " r0.35", Vector3(0, 30, 0)) # A run of paint


func read(i: int) -> void:
	Captions.say(self, COLORS[i].words)
	sound("diner_yard_hook", PLACES[i], -18.0, 1.5)
	if not i in dabs:
		dabs.append(i)
		_board.redraw()


func _paint(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color("cdbf9d"))
	DinerYard.write(on, "TRY IT HERE FIRST.  LOOK AT IT IN THE DARK.", Vector2(22, 34), 21, DinerYard.INK, "typed")
	for i: int in dabs.size():
		var color := COLORS[int(dabs[i])]
		var at := Vector2(24 + i * 76, 62)
		for stroke: int in 4: # Four strokes of a wide brush.
			var x := at.x + 6 + stroke * 15
			on.draw_line(Vector2(x, at.y + 7 * fposmod(stroke * 0.7, 1.0)), Vector2(x + 3, at.y + 140 - 12 * fposmod(stroke * 0.45, 1.0)), Color(String(color.color)), 17.0, true)
		DinerYard.write(on, String(color.name), Vector2(at.x + 32, 226), 15, DinerYard.INK, "hand", HORIZONTAL_ALIGNMENT_CENTER, 78.0)


func capture() -> Variant:
	return dabs


func restore(state: Variant) -> void:
	dabs = (state as Array).map(func(one: Variant) -> int: return int(one))
	_board.redraw()
