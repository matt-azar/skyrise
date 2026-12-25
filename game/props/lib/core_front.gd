class_name LibFront
## Draws the pages of a library book that aren't its own words: the bookplate, the
## title, the imprint with the library's marks, and the slip with the dates at the back.

const NAMES: Array[String] = ["M. Olsen", "R. Feld", "Agnes Tully", "J. Petrakis", "C. Whitlock", "Mrs. Dunne", "S. Abramson", "P. Okafor", "E. Lindqvist", "T. Moran", "Hattie Bloom", "G. Rossi", "W. Chu",
	"Nell Carver", "O. Brandt", "D. Fontaine", "Miss Pryor", "L. Santos", "B. Hartigan", "I. Novak", "F. Ames", "Y. Tanaka", "K. Doyle", "Rev. Stokes", "V. Marsh", "Lottie Kemp", "H. Zimmer", "A. Beaulieu"]
const MONTHS: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
const INKS: Array[Color] = [Color("2a3350"), Color("231f1c"), Color("4a3a2c"), Color("33486e")]
const STAMP := Color("5b3f78")
const ROWS := 13
const IVY_IN := 9 ## One slip in so many has her name.


static func draw(leaf: LibLeaf) -> void:
	if leaf.book.entry.has("draw_front"):
		(leaf.book.entry.draw_front as Callable).call(leaf)
		return
	match leaf.page:
		0:
			_bookplate(leaf)
		1:
			_title(leaf)
		2:
			_imprint(leaf)
		_:
			if leaf.page == leaf.book.slip_page():
				_slip(leaf)


# The bookplate.

static func _bookplate(leaf: LibLeaf) -> void:
	var ink := Color("1f2f55")
	var middle := leaf.left_margin() + LibPages.WIDTH / 2.0
	var plate := Rect2(middle - 340.0, 470.0, 680.0, 940.0)
	leaf.draw_rect(Rect2(plate.position + Vector2(5, 7), plate.size), Color(0.2, 0.12, 0.05, 0.25))
	leaf.draw_rect(plate, Color("eee5cc"))
	leaf.draw_rect(plate.grow(-18.0), ink, false, 5.0)
	leaf.draw_rect(plate.grow(-30.0), ink, false, 2.0)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := plate.get_center() + (plate.size / 2.0 - Vector2(52, 52)) * corner
		leaf.draw_circle(at, 8.0, ink)
		leaf.draw_arc(at, 16.0, 0.0, TAU, 24, ink, 2.0)
	leaf.middle("EX LIBRIS", 590.0, "garamond", 58, ink, 10.0)
	_lantern(leaf, Vector2(middle, 850.0), ink)
	leaf.middle("The Lanthorn Library", 1160.0, "garamond_italic", 58, ink)
	leaf.rule(1192.0, 200.0, ink)
	leaf.middle("OPEN TO WHOEVER IS AWAKE", 1246.0, "garamond", 25, ink, 4.0)
	var mark := String(leaf.book.entry.get("mark", ""))
	if not mark.is_empty():
		leaf.middle("No.", 1326.0, "garamond_italic", 28, ink)
		leaf.middle(mark, 1368.0, "hand", 50, Color("2b2b33"))


## The library's lantern, with rays.
static func _lantern(leaf: LibLeaf, at: Vector2, ink: Color) -> void:
	for i: int in 28:
		var way := Vector2.from_angle(TAU * i / 28.0)
		var long := 208.0 if i % 2 == 0 else 180.0
		if absf(way.x) > 0.24 or way.y > 0.0:
			leaf.draw_line(at + way * 134.0, at + way * long, ink, 2.5)
	leaf.draw_arc(at + Vector2(0, -150), 24.0, PI * 0.9, PI * 2.1, 20, ink, 5.0)
	leaf.draw_colored_polygon([at + Vector2(-16, -128), at + Vector2(16, -128), at + Vector2(66, -84), at + Vector2(-66, -84)], ink)
	leaf.draw_rect(Rect2(at + Vector2(-72, -84), Vector2(144, 9)), ink)
	leaf.draw_rect(Rect2(at + Vector2(-58, -75), Vector2(116, 158)), Color("f6eed8"))
	for x: float in [-58.0, 0.0, 58.0]:
		if x != 0.0:
			leaf.draw_line(at + Vector2(x, -75), at + Vector2(x, 83), ink, 6.0)
	leaf.draw_rect(Rect2(at + Vector2(-72, 83), Vector2(144, 10)), ink)
	leaf.draw_rect(Rect2(at + Vector2(-56, 93), Vector2(112, 14)), ink)
	leaf.draw_rect(Rect2(at + Vector2(-13, 22), Vector2(26, 61)), ink)
	var flame: PackedVector2Array = []
	for i: int in 25:
		var turn := TAU * i / 24.0
		var wide := 17.0 * sin(turn) * (1.0 - 0.45 * maxf(cos(turn), 0.0))
		flame.append(at + Vector2(wide, -14.0 - cos(turn) * (42.0 if cos(turn) > 0.0 else 24.0)))
	leaf.draw_polyline(flame, ink, 4.0)
	leaf.draw_line(at + Vector2(0, 22), at + Vector2(0, 2), ink, 3.0)


# The title page.

static func _title(leaf: LibLeaf) -> void:
	var book := leaf.book
	var about := book.entry
	var lines: Array = book.front
	if lines.size() < 2:
		lines = [String(about.get("title", "")), "by", LibBooks.author(about)]
	if not lines.any(func(line: String) -> bool: return str(int(about.get("year", 0))) in line) and int(about.get("year", 0)) > 0:
		lines = lines + [roman_year(int(about.year))]
	var named := _bare(String(about.get("title", "")))
	var writer := String(about.get("author", "")).get_slice(",", 0).to_lower()
	# What each line is decides its size, and what follows the author stands at the foot.
	var rows: Array[Array] = [] # [line, face, points, air, space before]
	var foot := -1
	var had_title := false
	for text: String in lines.slice(0, 16):
		var bare := _bare(text)
		var plain := text.replace("_", "")
		var small := bare.length() <= 3 or bare in ["by", "or", "and", "the", "withillustrations", "authorof"]
		if not bare.is_empty() and (bare in named or named in bare) and not small and not had_title:
			rows.append([plain.to_upper() if plain.length() < 50 else plain, "serif_bold" if book.face == "serif" else "garamond", 118 if plain.length() < 14 else 92 if plain.length() < 34 else 66, 4.0, 40.0])
			had_title = true
		elif not writer.is_empty() and writer in plain.to_lower() and foot < 0:
			rows.append([plain, book.face, 58, 2.0, 44.0])
			foot = rows.size()
		elif small:
			rows.append([plain, book.face + "_italic", 36, 0.0, 44.0])
		elif foot >= 0:
			rows.append([plain, book.face, 34, 2.0, 12.0])
		else:
			rows.append([plain, book.face + "_italic", 46, 0.0, 26.0])
	var made: Array[Array] = []
	var tall := 0.0
	for row: Array in rows:
		var words := TextParagraph.new()
		words.width = LibPages.WIDTH - 40.0
		words.alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.break_flags = LibPages.BREAK
		words.add_string(String(row[0]), LibType.spaced(row[1], row[3]), int(row[2]))
		var step := float(row[2]) * 1.24
		made.append([words, step, float(row[4])])
		tall += float(row[4]) + step * words.get_line_count()
	var room := 1330.0
	var tight := minf(room / tall, 1.0)
	var y := 380.0
	var sharp := leaf.size.y / LibPages.SHEET.y
	var low := 0.0 # The foot of the page begins here, if there is room between.
	if foot >= 0 and foot < made.size():
		for row: Array in made.slice(foot):
			low += float(row[2]) + float(row[1]) * (row[0] as TextParagraph).get_line_count()
		low = 1730.0 - low
	for i: int in made.size():
		if i == foot and low > y + 120.0:
			_ornament(leaf, (y + low) / 2.0 + 10.0)
			y = low
		var words := made[i][0] as TextParagraph
		y += float(made[i][2]) * tight
		for k: int in words.get_line_count():
			var x := leaf.left_margin() + 20.0 + (words.width - words.get_line_width(k)) / 2.0
			words.draw_line(leaf.get_canvas_item(), Vector2(x, y), k, book.ink, sharp)
			y += float(made[i][1]) * tight
	if foot < 0 or foot >= made.size():
		_ornament(leaf, minf(y + 130.0, 1700.0))


static func roman_year(year: int) -> String:
	return LibPages.roman(year)


static func _bare(text: String) -> String:
	var out := ""
	for letter: String in text.to_lower():
		if letter >= "a" and letter <= "z" or letter >= "0" and letter <= "9":
			out += letter
	return out


static func _ornament(leaf: LibLeaf, y: float) -> void:
	var middle := leaf.left_margin() + LibPages.WIDTH / 2.0
	leaf.draw_colored_polygon([Vector2(middle, y - 14), Vector2(middle + 14, y), Vector2(middle, y + 14), Vector2(middle - 14, y)], leaf.book.ink)
	for side: float in [-1.0, 1.0]:
		leaf.draw_line(Vector2(middle + side * 30.0, y), Vector2(middle + side * 150.0, y), leaf.book.ink, 3.0)
		leaf.draw_circle(Vector2(middle + side * 162.0, y), 4.0, leaf.book.ink)


# The back of the title.

static func _imprint(leaf: LibLeaf) -> void:
	var about := leaf.book.entry
	var is_own := leaf.book.id.begins_with(LibBooks.OWN)
	var mark := leaf.line(String(about.get("mark", "")), "hand", 74)
	leaf.draw_set_transform(Vector2.ZERO, -0.02, leaf.size / LibPages.SHEET)
	leaf.put(mark, Vector2(leaf.left_margin() + 20.0, 250.0), Color("55524e", 0.85))
	leaf.draw_set_transform(Vector2.ZERO, 0.0, leaf.size / LibPages.SHEET)
	var source := String(about.get("source", ""))
	var lines: Array = ["The words of this copy are those of Project", "Gutenberg’s edition, and belong to everybody."] if "gutenberg" in source else ["The pages of this copy are old enough", "to belong to everybody."]
	if is_own:
		lines = ["Written, set and bound in the bindery", "of the Lanthorn Library.", "", "The only copy."]
	for i: int in lines.size():
		leaf.middle(lines[i], 1500.0 + i * 50.0, leaf.book.face, 34, leaf.book.ink)
	_oval(leaf, Vector2(leaf.left_margin() + LibPages.WIDTH / 2.0, 900.0), -0.09 + (leaf.book.id.hash() % 9) * 0.02)


## The library's rubber stamp.
static func _oval(leaf: LibLeaf, at: Vector2, turn: float) -> void:
	var grow := leaf.size / LibPages.SHEET
	leaf.draw_set_transform(at * grow, turn, grow)
	var ink := Color(STAMP, 0.62)
	for inset: float in [0.0, 14.0]:
		var ring: PackedVector2Array = []
		for i: int in 65:
			ring.append(Vector2.from_angle(TAU * i / 64.0) * Vector2(250.0 - inset, 132.0 - inset))
		leaf.draw_polyline(ring, ink, 5.0 if inset == 0.0 else 2.0)
	for row: Array in [["THE LANTHORN", 38, -22.0], ["LIBRARY", 38, 26.0], ["NEW YORK · 1911", 24, 70.0]]:
		var words := leaf.line(row[0], "typed", int(row[1]))
		leaf.put(words, Vector2(-words.get_size().x / 2.0, float(row[2])), ink)
	leaf.draw_set_transform(Vector2.ZERO, 0.0, grow)


# The slip.

## Who had the book out, and until when: [[name, "MAR 14 1923"], ...], oldest first.
static func loans(id: String, year: int, due := "") -> Array[Array]:
	var out: Array[Array] = []
	if not id.begins_with(LibBooks.OWN):
		var dice := RandomNumberGenerator.new()
		dice.seed = id.hash()
		var many := dice.randi_range(4, ROWS - 3)
		var from := maxf(year + 1.0, 1912.0)
		var years: Array[float] = []
		for i: int in many:
			years.append(from + (2019.0 - from) * pow(dice.randf(), 1.6))
		years.sort()
		var last := ""
		for when: float in years:
			var who := NAMES[dice.randi() % NAMES.size()]
			if who == last:
				continue
			last = who
			out.append([who, "%s %d %d" % [MONTHS[dice.randi() % 12], dice.randi_range(1, 28), int(when)]])
		if has_ivy(id):
			out.append(["Ivy", stamp_of(Time.get_unix_time_from_system() + 86400.0)])
	if not due.is_empty():
		out.append(["", due])
	return out


static func has_ivy(id: String) -> bool:
	return absi((id + "ivy").hash()) % IVY_IN == 0


## "DEC 25 1911" for a moment, on the clock of this computer.
static func stamp_of(unix: float) -> String:
	var day := Time.get_date_dict_from_unix_time(int(unix + Time.get_time_zone_from_system().bias * 60.0))
	return "%s %d %d" % [MONTHS[int(day.month) - 1], day.day, day.year]


static func _slip(leaf: LibLeaf) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = leaf.book.id.hash() + 7
	var grow := leaf.size / LibPages.SHEET
	var wide := 860.0
	var tall := 1320.0
	leaf.draw_set_transform(Vector2(leaf.left_margin() + (LibPages.WIDTH - wide) / 2.0, 330.0) * grow, dice.randf_range(-0.012, 0.012), grow)
	leaf.draw_rect(Rect2(6, 8, wide, tall), Color(0.2, 0.12, 0.05, 0.22))
	leaf.draw_rect(Rect2(0, 0, wide, tall), Color("efe3c2"))
	leaf.draw_rect(Rect2(0, 0, wide, 26), Color("dccb9d")) # The gum.
	var print_ink := Color("3a332b")
	for row: Array in [["THE LANTHORN LIBRARY", "typed", 46, 110.0], ["This book is due on the last date stamped below.", "serif_italic", 32, 164.0], ["We will not send anyone.", "serif_italic", 32, 204.0]]:
		var words := leaf.line(row[0], row[1], int(row[2]))
		leaf.put(words, Vector2((wide - words.get_size().x) / 2.0, float(row[3])), print_ink)
	var top := 250.0
	var step := (tall - top - 40.0) / ROWS
	for i: int in ROWS + 1:
		leaf.draw_line(Vector2(40, top + i * step), Vector2(wide - 40, top + i * step), Color("8a7a92", 0.7), 2.0)
	leaf.draw_line(Vector2(wide * 0.52, top), Vector2(wide * 0.52, top + ROWS * step), Color("8a7a92", 0.7), 2.0)
	var list := loans(leaf.book.id, int(leaf.book.entry.get("year", 1911)), leaf.due)
	for i: int in mini(list.size(), ROWS):
		var foot := top + (i + 1) * step - 18.0
		var who := leaf.line(list[i][0], "hand", 54 + dice.randi_range(-4, 4))
		leaf.put(who, Vector2(70.0 + dice.randf_range(-12.0, 24.0), foot - dice.randf_range(0.0, 6.0)), Color(INKS[dice.randi() % INKS.size()], 0.9))
		var stamp := leaf.line(list[i][1], "typed", 42)
		leaf.put(stamp, Vector2(wide * 0.52 + 44.0 + dice.randf_range(-14.0, 26.0), foot + dice.randf_range(-7.0, 7.0)), Color(STAMP.lerp(Color("23407a"), dice.randf() * 0.7), dice.randf_range(0.5, 0.88)))
	leaf.draw_set_transform(Vector2.ZERO, 0.0, grow)
