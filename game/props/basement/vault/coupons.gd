extends Prop
## A bond with its coupons still on, and the bank's scissors. Each coupon was worth
## twenty-five dollars on its day, for as long as anyone was paying.

const COLUMNS := 4
const ROWS := 3

var clipped := 0

var _pieces: Array[Node3D] = []
var _scissors: Node3D
var _station: PropStation


func _ready() -> void:
	remember()
	box(Vector3(0.34, 0.002, 0.16), Vector3(0, 0.002, -0.1), "#d6e0c4 r0.7")
	for line: Array in [["ZENITH TUNNEL COMPANY", 0.02, -0.15, "serif_bold"], ["ONE THOUSAND DOLLARS IN GOLD", 0.012, -0.12, "serif"], ["due when the tunnel is finished", 0.013, -0.09, "script"]]:
		words(line[0], line[1], Vector3(0, 0.004, line[2]), Color("24402e"), line[3]).rotation.x = -PI / 2.0
	for i: int in COLUMNS * ROWS:
		@warning_ignore("integer_division")
		var piece := pivot(Vector3(-0.1275 + (i % COLUMNS) * 0.085, 0.002, 0.005 + (i / COLUMNS) * 0.055))
		box(Vector3(0.083, 0.0015, 0.053), Vector3.ZERO, "#dfe6cc r0.7", piece)
		words("$25  No. %d\n%s 1, %d" % [i + 1, "MAY" if i % 2 == 0 else "NOV", 1927 + (i + 1) / 2], 0.0095, Vector3(0, 0.0012, 0), Color("24402e"), "serif", piece).rotation.x = -PI / 2.0
		_pieces.append(piece)
	_scissors = pivot(Vector3(0.24, 0.008, 0.02))
	for side: float in [-1.0, 1.0]:
		var blade := box(Vector3(0.01, 0.003, 0.09), Vector3(side * 0.004, 0, -0.045), "steel", _scissors)
		blade.rotation.y = side * 0.09
		var bow := lathe([Vector2(0.012, 0), Vector2(0.016, 0.003), Vector2(0.012, 0.006)], Vector3(side * 0.016, -0.003, 0.035), "#16171a r0.4", _scissors)
		bow.scale.z = 1.4
	_station = station("Clip the coupons", "[Space]  Clip the next one      [Esc]  Put down the scissors", Vector3(0.6, 0.06, 0.4), Vector3(0.05, 0.03, 0), Vector3(0, 0.42, 0.3), Vector3(0, 0, 0.01))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			clip())
	_show()
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return clipped


func restore(state: Variant) -> void:
	clipped = int(state)
	_show()


func clip() -> void:
	if clipped >= _pieces.size():
		clipped = 0
		_show()
		sound("bowling_paper", Vector3.ZERO, -8.0)
		Captions.say(self, "Under it is another bond, just the same.")
		return
	var piece := _pieces[clipped]
	clipped += 1
	sound("vault_snip", piece.position, -4.0, randf_range(0.95, 1.05))
	var tween := create_tween()
	tween.tween_property(_scissors, "position", piece.position + Vector3(0.045, 0.01, 0.05), 0.12)
	tween.tween_callback(_show)
	var says: Array[String] = ["Twenty-five dollars, paid.", "Paid, with a smile.", "Paid.", "Paid, and the tunnel is nearly under the river.", "Paid.", "Paid late.", "Not paid. The bank was shut.", "Not paid. The tunnel had water in it.", "Not paid.", "Paid. By whom?", "Paid. The tunnel is going well, they said. They never said where.", "Paid. The last one is still warm from the press."]
	Captions.say(self, says[clipped - 1])


func _show() -> void:
	for i: int in _pieces.size():
		_pieces[i].visible = i >= clipped
