class_name CasinoVowsCounter
extends CasinoVowsProp
## The wedding counter: a machine that types the license, the packages, the rings, the
## flowers, the music and the vows. Everything has a default, and nothing costs anything.

const TOP := 0.95
const LONGEST := 22
const LEFTS: Array[String] = ["A Hat", "The Elevator", "One Red Shoe", "A Good Lamp", "The Left Glove", "Dinah's Microphone", "Room Service", "Tuesday", "A Cactus", "The Night Shift"]
const RIGHTS: Array[String] = ["Another Hat", "The Stairs", "One Blue Shoe", "The Light Switch", "The Right Glove", "The Quiet After", "Breakfast", "Wednesday", "A Balloon", "The Morning"]
const PACKAGES: Array[Array] = [
	["THE QUICK ORBIT", "For parties with a cab waiting", "The Quick Orbit. A song, a promise and out the door."],
	["THE ELEVEN MINUTES", "Our best seller.  Actual time: about two", "The Eleven Minutes. It takes about two. The other nine are for the photographs."],
	["THE PERIHELION", "With words about a comet, and stars that fall", "The Perihelion. Everything, with stars."],
]
const RINGS: Array[Array] = [["Two gold bands", "#ffcf6a r0.18 m1"], ["Two cigar bands", "#a33a2a r0.5"], ["Two brass washers", "#b08d4a r0.4 m0.9"], ["Two five-dollar chips, drilled", "#f3ead2 r0.4"]]
const SONGS: Array[String] = ["BRIDAL CHORUS", "ODE TO JOY", "CANON IN D", "BEV'S OWN"]
const PROMISES: Array[Array] = [["SHORT", "Kind, on time, and the last of the coffee."], ["LONG", "Stay when it's dull, laugh when it isn't funny, hold the elevator."], ["HONEST", "Nobody knows how this goes. Find out together."]]
const BUDS: Array[String] = ["Paper. They were cut from old keno tickets.", "Silk. Dusted every night, by whoever dusts.", "Plastic. Guaranteed to outlast everyone."]

var _station: PropStation
var _names: Array[String] = ["", ""]
var _picks: Array[int] = [0, 0]
var _field := 0
var _lines: Array[Label3D] = []
var _stamp: Label3D
var _marks: Dictionary[String, MeshInstance3D] = {}
var _spots: Dictionary[String, Array] = {}
var _carriage: Node3D
var _take: Interactable
var _keys: Node3D


static func number_text(number: int) -> String:
	return "%d,%03d" % [number / 1000, number % 1000]


func _ready() -> void:
	_build_machine()
	_build_board()
	await FloorManager.breathe(self)
	_build_choices()
	when_restored(_show)
	FloorManager.when_complete(func() -> void:
		var service := CasinoVowsService.of(self)
		if service != null:
			service.changed.connect(_show))


# --- The license


func _build_machine() -> void:
	var at := Vector3(1.55, TOP, 0.02)
	var body := pivot(at)
	rounded(Vector3(0.44, 0.1, 0.4), 0.03, Vector3(0, 0.05, 0), "#2fa39b r0.35", body)
	rounded(Vector3(0.44, 0.09, 0.18), 0.03, Vector3(0, 0.13, -0.1), "#2fa39b r0.35", body)
	for row: int in 4:
		for i: int in 10:
			cylinder(0.011, 0.012, Vector3((i - 4.5) * 0.034 + (row % 2) * 0.008, 0.106 + (3 - row) * 0.008, 0.05 + row * 0.033 - 0.0), WHITE, body)
	rounded(Vector3(0.2, 0.012, 0.018), 0.005, Vector3(0, 0.104, 0.182), WHITE, body)
	merge_parts(body)
	words("LICENSE MACHINE", 0.018, Vector3(0, 0.135, -0.008), Color("ffe9c0"), "sign", body)
	_carriage = pivot(Vector3(0, 0.19, -0.1), body)
	cylinder(0.022, 0.42, Vector3.ZERO, INK, _carriage).rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		cylinder(0.025, 0.02, Vector3(side * 0.225, 0, 0), BRASS, _carriage).rotation.z = PI / 2.0
	merge_parts(_carriage)
	var paper := pivot(Vector3(0, 0.01, 0.018), _carriage)
	paper.rotation.x = -0.24
	box(Vector3(0.27, 0.23, 0.0015), Vector3(0, 0.115, 0), "#f4ecd6 r0.95", paper)
	box(Vector3(0.25, 0.21, 0.001), Vector3(0, 0.115, 0.0006), "#e7a99a r0.95", paper)
	box(Vector3(0.246, 0.206, 0.001), Vector3(0, 0.115, 0.0009), "#f4ecd6 r0.95", paper)
	for row: Array in [["LICENSE TO WED", 0.019, 0.197, "sign", "c8452f"], ["", 0.0095, 0.176, "typed", "26241f"], ["", 0.0155, 0.147, "typed", "26241f"], ["and", 0.013, 0.122, "script", "c8452f"], ["", 0.0155, 0.097, "typed", "26241f"], ["Good until the comet comes back", 0.009, 0.066, "serif_italic", "26241f"], ["Rev. Bev Lark", 0.016, 0.04, "hand", "22305c"]]:
		_lines.append(words(row[0], row[1], Vector3(0, row[2], 0.0018), Color(row[4] as String), row[3], paper))
	_stamp = words("MARRIED", 0.034, Vector3(0.05, 0.06, 0.0022), Color(0.78, 0.16, 0.14, 0.8), "sign", paper)
	_stamp.rotation.z = 0.28
	_station = station("Type the license", "", Vector3(0.44, 0.22, 0.34), at + Vector3(0, 0.12, 0.05), at + Vector3(0, 0.46, 0.5), at + Vector3(0, 0.24, -0.06))
	_station.field_of_view = 50.0
	_station.began.connect(_start_typing)
	_station.finished.connect(_show)
	_station.pressed.connect(_typed)
	_take = handle("Take your license", Vector3(0.3, 0.22, 0.06), at + Vector3(0, 0.32, -0.1), func(player: Player) -> void: _hand_over(player))


func _start_typing() -> void:
	_field = 0
	var about := notes(self)
	about.erase("license")
	_names = [String(about.get("left", "")), String(about.get("right", ""))]
	_tell_typing()
	_show()


func _tell_typing() -> void:
	_station.say_hint("%s party:  type a name, or [Up] [Down] for ideas      [Enter]  %s      [Esc]  Stop" % [["First", "Second"][_field], ["Next", "Stamp it"][_field]])


func _typed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.keycode if key.keycode != 0 else key.physical_keycode:
		KEY_UP, KEY_DOWN:
			var ideas := LEFTS if _field == 0 else RIGHTS
			_picks[_field] = posmod(_picks[_field] + (1 if key.keycode == KEY_DOWN else -1), ideas.size())
			_names[_field] = ideas[_picks[_field]]
			_strike(0.9)
		KEY_ENTER, KEY_KP_ENTER:
			if not key.echo:
				accept()
			return
		KEY_BACKSPACE:
			_names[_field] = _names[_field].left(-1)
			_strike(0.8)
		_:
			if key.unicode >= 32 and key.unicode != 127 and _names[_field].length() < LONGEST:
				_names[_field] += char(key.unicode)
				_strike(1.0)
	_show()


func _strike(pitch: float) -> void:
	sound("penthouse_study_key", _station.position, -9.0, pitch * randf_range(0.95, 1.05))
	_carriage.position.x = 0.02 - _names[_field].length() * 0.002


## Takes the name in this line. After the second the license is stamped.
func accept() -> void:
	if _names[_field].strip_edges().is_empty():
		_names[_field] = (LEFTS if _field == 0 else RIGHTS)[_picks[_field]]
	sound("penthouse_study_return", _station.position, -10.0)
	if _field == 0:
		_field = 1
		_tell_typing()
		_show()
		return
	var about := notes(self)
	about["left"] = _names[0].strip_edges()
	about["right"] = _names[1].strip_edges()
	sound("hotel_stamp", _station.position, -4.0)
	fact("casino_vows_license")
	_station.leave()
	Captions.say(self, "%s and %s. Press Bev's button at the altar when everyone's ready." % [about.left, about.right], 5.0)
	_show()


func _hand_over(player: Player) -> void:
	var about := notes(self)
	var license: Array = about.get("license", [])
	if license.is_empty():
		return
	about.erase("license")
	sound("penthouse_study_paper", _station.position, -8.0)
	Hands.of(player).take(paper_of(license))
	_show()


## A signed license to carry. F brings it up to read.
static func paper_of(license: Array) -> Held:
	var held := Held.new(&"casino_vows_license", "Marriage license", Vector3(0.22, 0.004, 0.18))
	var sheet := MeshInstance3D.new()
	sheet.mesh = Blocks.box_mesh(Vector3(0.24, 0.18, 0.001), "#f4ecd6 r0.95")
	held.add_child(sheet)
	for row: Array in [["LICENSE TO WED", 0.018, 0.066, "sign", "c8452f"], ["No. " + number_text(int(license[0])), 0.009, 0.046, "typed", "26241f"], [license[1], 0.0145, 0.02, "typed", "26241f"], ["and", 0.012, -0.002, "script", "c8452f"], [license[2], 0.0145, -0.024, "typed", "26241f"], ["Good until the comet comes back", 0.0085, -0.05, "serif_italic", "26241f"], ["Rev. Bev Lark", 0.014, -0.071, "hand", "22305c"]]:
		var label := Label3D.new()
		label.text = String(row[0])
		label.font = Lettering.font(row[3])
		label.font_size = 64
		label.outline_size = 0
		label.pixel_size = float(row[1]) / 64.0
		label.modulate = Color(row[4] as String)
		label.position = Vector3(0, row[2], 0.0012)
		held.add_child(label)
		var wide := label.get_aabb().size.x
		if wide > 0.21:
			label.pixel_size *= 0.21 / wide
	var low := Transform3D(Basis.from_euler(Vector3(-0.35, -0.2, 0.05)), Vector3(0.17, -0.16, -0.42))
	var near := Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.25))
	held.pose = low
	held.verb = "Read"
	held.on_use = func(player: Player) -> void:
		held.pose = near if held.pose == low else low
		held.basis = held.pose.basis
		held.verb = "Read" if held.pose == low else "Lower"
		Hands.of(player).describe()
	return held


# --- The choices


func _build_board() -> void:
	words("WEDDINGS", 0.1, Vector3(0, 2.37, -0.475), Color("ffd68a"), "sign")
	for i: int in 3:
		var y := 2.2 - i * 0.215
		words(PACKAGES[i][0], 0.062, Vector3(-0.56, y, -0.475), Color("f4e8cc"), "sign").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words(PACKAGES[i][1], 0.029, Vector3(-0.56, y - 0.064, -0.475), Color("8fe0da"), "sign_light").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_choice("package", i, Vector3(-0.63, y - 0.02, -0.468), PACKAGES[i][0].capitalize(), Vector3(1.36, 0.2, 0.05), Vector3(0, y - 0.03, -0.47), PACKAGES[i][2])
	words("ALL ON THE HOUSE.  THE HOUSE CRIES AT WEDDINGS.", 0.024, Vector3(0, 1.595, -0.475), Color("ffd68a"), "sign_light")


func _build_choices() -> void:
	var still := pivot(Vector3.ZERO)
	# Rings on velvet.
	rounded(Vector3(0.5, 0.03, 0.2), 0.01, Vector3(0.88, TOP + 0.015, 0.1), "#3a1730 r1", still)
	_card(still, "RINGS", Vector3(0.88, TOP, -0.06))
	for i: int in 4:
		var x := 1.06 - i * 0.12
		var middle := Vector3(x, TOP + 0.03, 0.1)
		for side: float in [-1.0, 1.0]:
			var band := part(Shapes.lathe(PackedVector2Array([Vector2(0.0125, 0), Vector2(0.0155, 0), Vector2(0.0155, 0.006), Vector2(0.0125, 0.006), Vector2(0.0125, 0)]), Blocks.material(RINGS[i][1]), 20), middle + Vector3(side * 0.02, 0, 0), still)
			band.rotation.x = 0.25
		_choice("rings", i, middle + Vector3(0, 0.0, 0.068), RINGS[i][0], Vector3(0.115, 0.1, 0.2), middle + Vector3(0, 0.03, 0), "%s. Bev will bring them to the altar." % RINGS[i][0])
	# The music box: four buttons that tell the organ what to play.
	rounded(Vector3(0.46, 0.2, 0.16), 0.03, Vector3(0.28, TOP + 0.1, 0.02), "#c8452f r0.35", still)
	box(Vector3(0.4, 0.13, 0.004), Vector3(0.28, TOP + 0.092, 0.101), "#f3ead2 r0.5", still)
	_card(still, "MUSIC", Vector3(0.28, TOP + 0.2, 0.0))
	for i: int in 4:
		var y := TOP + 0.14 - i * 0.031
		var label := words(SONGS[i], 0.019, Vector3(0.145, y, 0.104), Color("3a1730"), "sign")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_choice("music", i, Vector3(0.115, y, 0.104), SONGS[i].capitalize(), Vector3(0.4, 0.031, 0.03), Vector3(0.28, y, 0.11), "", 0.007)
	# The vows, on three cards.
	_card(still, "VOWS", Vector3(-0.42, TOP, -0.06))
	for i: int in 3:
		var x := -0.22 - i * 0.2
		var card := box(Vector3(0.17, 0.2, 0.004), Vector3(x, TOP + 0.1, 0.08), "#f4ecd6 r0.9", still)
		card.rotation.x = -0.3
		words(PROMISES[i][0], 0.024, Vector3(x, TOP + 0.165, 0.065), Color("c8452f"), "sign").rotation.x = -0.3
		var text := words(PROMISES[i][1], 0.0145, Vector3(x, TOP + 0.09, 0.088), Color("22305c"), "hand")
		text.rotation.x = -0.3
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.width = 0.145 / text.pixel_size
		_choice("vows", i, Vector3(x, TOP + 0.01, 0.14), "The %s vows" % String(PROMISES[i][0]).to_lower(), Vector3(0.18, 0.2, 0.08), Vector3(x, TOP + 0.1, 0.09), "“%s”" % PROMISES[i][1])
	# Three vases.
	_card(still, "FLOWERS", Vector3(-1.45, TOP, 0.2))
	for i: int in 3:
		var at := Vector3(-1.15 - i * 0.3, TOP, 0.02)
		lathe([Vector2(0.045, 0), Vector2(0.06, 0.02), Vector2(0.045, 0.11), Vector2(0.03, 0.15), Vector2(0.042, 0.19), Vector2(0.034, 0.19), Vector2(0, 0.14)], at, [WHITE, "#c8452f r0.35", "#d9a441 r0.35"][i], still)
		var places: Array[Transform3D] = []
		for n: int in 22:
			var up := 1.0 - (n + 0.5) / 22.0
			var way := Vector3(cos(n * 2.4) * sqrt(1.0 - up * up), up, sin(n * 2.4) * sqrt(1.0 - up * up))
			places.append(Transform3D(Basis(Quaternion(Vector3.BACK, way)), at + Vector3(0, 0.24, 0) + way * 0.1))
		CasinoVowsFlowers.at(self, places, i, 0.095)
		_choice("flowers", i, at + Vector3(0, 0.005, 0.085), CasinoVowsFlowers.KINDS[i].capitalize() + " flowers", Vector3(0.26, 0.4, 0.2), at + Vector3(0, 0.2, 0), BUDS[i])
	merge_parts(still)


func _card(root: Node3D, title: String, at: Vector3) -> void:
	box(Vector3(0.15, 0.045, 0.006), at + Vector3(0, 0.0225, 0), "#3a1730 r0.5", root)
	words(title, 0.024, at + Vector3(0, 0.0225, 0.0045), Color("ffd68a"), "sign")


## One of several things to pick. A small lamp beside it shows which is picked.
func _choice(what: String, i: int, lamp_at: Vector3, title: String, size: Vector3, at: Vector3, says: String, radius := 0.011) -> void:
	if not _marks.has(what):
		_marks[what] = ball(radius, lamp_at, "#ffb23a g3")
		_spots[what] = []
	_spots[what].append(lamp_at)
	handle(title, size, at, func(_player: Player) -> void: pick(what, i, says))


func pick(what: String, i: int, says := "") -> void:
	notes(self)[what] = i
	sound("click", _spots[what][i], -8.0)
	if not says.is_empty():
		Captions.say(self, says, 4.0)
	if what == "music":
		var organ := CasinoVowsOrgan.of(self)
		var service := CasinoVowsService.of(self)
		if organ != null and organ.bench.player == null and service != null and not service.is_running:
			organ.play(i, 7.0) # A taste of it.
	_show()
	var altar := CasinoVowsService.of(self)
	if altar != null:
		altar.refresh()


func _show() -> void:
	var about := notes(self)
	for what: String in _marks:
		var pick_ := clampi(int(about.get(what, 1 if what in ["package", "vows", "flowers"] else 0)), 0, _spots[what].size() - 1)
		_marks[what].position = _spots[what][pick_]
	var license: Array = about.get("license", [])
	var typing := _station.in_use()
	var number := CasinoVowsService.FIRST_NUMBER + int(about.get("weddings", 0))
	_lines[1].text = "No. " + number_text(int(license[0]) if not license.is_empty() else number)
	for i: int in 2:
		var shown: String = String(license[i + 1]) if not license.is_empty() else (_names[i] + ("_" if i == _field else "")) if typing else String(about.get(["left", "right"][i], ""))
		var label := _lines[2 + i * 2]
		label.text = shown if not shown.is_empty() else ". . . . . . . . . . ."
		label.pixel_size = 0.0155 / 64.0
		var wide := label.get_aabb().size.x
		if wide > 0.23:
			label.pixel_size *= 0.23 / wide
	_stamp.visible = not license.is_empty()
	_take.enabled = not license.is_empty()
	_take.collision_layer = Interactable.LAYER if not license.is_empty() else 0
