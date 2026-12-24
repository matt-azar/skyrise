class_name LabSignalsPrograms
## What the Halverson 60 does with a card. The first word names the program and the
## numbers after it are its work. Anything it doesn't know, it prints very large.

const WIDE := 60
const CARDS: Array[Array] = [["FACTORS 437", "Which widths can hold it"], ["PRIMES 300", "Numbers that hold nothing"], ["CALENDAR 11 1962", "This month"], ["GROW 28", "One rule, over and over"], ["VISITOR", "A forecast"], ["MOON", "Tonight's"], ["HELLO", "Manners"]]
const FONT := {
	"A": [".###.", "#...#", "#####", "#...#", "#...#"], "B": ["####.", "#...#", "####.", "#...#", "####."], "C": [".####", "#....", "#....", "#....", ".####"], "D": ["####.", "#...#", "#...#", "#...#", "####."],
	"E": ["#####", "#....", "####.", "#....", "#####"], "F": ["#####", "#....", "####.", "#....", "#...."], "G": [".####", "#....", "#..##", "#...#", ".####"], "H": ["#...#", "#...#", "#####", "#...#", "#...#"],
	"I": ["#####", "..#..", "..#..", "..#..", "#####"], "J": ["..###", "...#.", "...#.", "#..#.", ".##.."], "K": ["#..#.", "#.#..", "##...", "#.#..", "#..#."], "L": ["#....", "#....", "#....", "#....", "#####"],
	"M": ["#...#", "##.##", "#.#.#", "#...#", "#...#"], "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#"], "O": [".###.", "#...#", "#...#", "#...#", ".###."], "P": ["####.", "#...#", "####.", "#....", "#...."],
	"Q": [".###.", "#...#", "#.#.#", "#..#.", ".##.#"], "R": ["####.", "#...#", "####.", "#..#.", "#...#"], "S": [".####", "#....", ".###.", "....#", "####."], "T": ["#####", "..#..", "..#..", "..#..", "..#.."],
	"U": ["#...#", "#...#", "#...#", "#...#", ".###."], "V": ["#...#", "#...#", "#...#", ".#.#.", "..#.."], "W": ["#...#", "#...#", "#.#.#", "##.##", "#...#"], "X": ["#...#", ".#.#.", "..#..", ".#.#.", "#...#"],
	"Y": ["#...#", ".#.#.", "..#..", "..#..", "..#.."], "Z": ["#####", "...#.", "..#..", ".#...", "#####"], "0": [".###.", "#..##", "#.#.#", "##..#", ".###."], "1": ["..#..", ".##..", "..#..", "..#..", ".###."],
	"2": ["####.", "....#", ".###.", "#....", "#####"], "3": ["####.", "....#", ".###.", "....#", "####."], "4": ["#..#.", "#..#.", "#####", "...#.", "...#."], "5": ["#####", "#....", "####.", "....#", "####."],
	"6": [".###.", "#....", "####.", "#...#", ".###."], "7": ["#####", "...#.", "..#..", ".#...", ".#..."], "8": [".###.", "#...#", ".###.", "#...#", ".###."], "9": [".###.", "#...#", ".####", "....#", ".###."],
	"!": ["..#..", "..#..", "..#..", ".....", "..#.."], "?": [".###.", "#...#", "..##.", ".....", "..#.."], ".": [".....", ".....", ".....", ".....", "..#.."],
}


## The page a card prints.
static func run(card: String) -> Array:
	var words := card.strip_edges().to_upper().split(" ", false)
	if words.is_empty():
		return ["CARD IS BLANK.", "", "THE MACHINE ENJOYED THE REST."]
	var numbers: Array[int] = []
	for word: String in words.slice(1):
		if word.is_valid_int():
			numbers.append(clampi(word.to_int(), 0, 999999))
	var lines: Array = ["HALVERSON 60    CARD: " + " ".join(words).left(34), "-".repeat(WIDE - 4), ""]
	match words[0]:
		"FACTORS":
			lines.append_array(_factors(numbers[0] if not numbers.is_empty() else 437))
		"PRIMES":
			lines.append_array(_primes(clampi(numbers[0] if not numbers.is_empty() else 100, 2, 900)))
		"CALENDAR":
			lines.append_array(_calendar(numbers))
		"GROW":
			lines.append_array(_grow(clampi(numbers[0] if not numbers.is_empty() else 28, 1, 28)))
		"MOON":
			lines.append_array(_moon())
		"VISITOR":
			lines.append_array(_visitor())
		"HELLO":
			lines.append_array(["HELLO.", "", "I AM A HALVERSON 60. I CAN ADD.", "I HAVE BEEN ASKED TO BE POLITE TO YOU.", "", "IF YOU ARE THE ONE THEY ARE WAITING FOR,", "THEY SAY YOU NEED NOT SIGN ANYTHING.", "", "IF YOU ARE NOT, PLEASE TURN OFF THE LIGHTS."])
		"ADD":
			var sum := 0
			for number: int in numbers:
				sum += number
				lines.append(str(number).lpad(12))
			lines.append_array(["-".repeat(12), str(sum).lpad(12)])
		"TIMES":
			var by := numbers[0] if not numbers.is_empty() else 7
			for i: int in range(1, 13):
				lines.append("%3d X %d = %d" % [i, by, i * by])
		_:
			lines = ["NOT A PROGRAM. PRINTING IT NICELY INSTEAD.", ""]
			lines.append_array(_banner(card.strip_edges().to_upper()))
	return lines


static func _factors(number: int) -> Array:
	number = clampi(number, 1, 99999)
	var lines: Array = ["%d PULSES WILL FILL WHOLE ROWS" % number, "IF A ROW IS THIS LONG:", ""]
	var found := 0
	for wide: int in range(8, 41):
		if number % wide == 0:
			found += 1
			lines.append("   WIDTH %2d     %3d ROWS" % [wide, number / wide])
	if found == 0:
		lines.append("   NO WIDTH FROM 8 TO 40 DOES IT.")
	lines.append_array(["", "THE REST IS UP TO YOUR EYES."])
	return lines


static func _primes(top: int) -> Array:
	var lines: Array = []
	var line := ""
	for number: int in range(2, top + 1):
		var whole := true
		var by := 2
		while by * by <= number:
			if number % by == 0:
				whole = false
				break
			by += 1
		if whole:
			line += str(number).lpad(5)
			if line.length() >= 55:
				lines.append(line)
				line = ""
	if not line.is_empty():
		lines.append(line)
	lines.append_array(["", "THEY DO NOT STOP. THE MACHINE DID."])
	return lines


static func _calendar(numbers: Array[int]) -> Array:
	var month := clampi(numbers[0] if numbers.size() > 0 else 11, 1, 12)
	var year := clampi(numbers[1] if numbers.size() > 1 else 1962, 1800, 2199)
	var names: Array[String] = ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
	var days: Array[int] = [31, 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var lines: Array = ["          %s %d" % [names[month - 1], year], "", "  SUN  MON  TUE  WED  THU  FRI  SAT"]
	var first := int(Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": 1})).weekday)
	var line := " ".repeat(first * 5)
	for day: int in range(1, days[month - 1] + 1):
		var home := month == 11 and year == 1962 and day == 14
		line += ("*" + str(day) if home else str(day)).lpad(5)
		if line.length() >= 35 or day == days[month - 1]:
			lines.append(line)
			line = ""
	if month == 11 and year == 1962:
		lines.append_array(["", "* EVERYBODY HOME BY SIX."])
	return lines


## Every cell looks at the three above it.
static func _grow(rows: int) -> Array:
	var lines: Array = []
	var cells := PackedByteArray()
	cells.resize(57)
	cells[28] = 1
	for row: int in rows:
		var line := ""
		for cell: int in cells:
			line += "*" if cell == 1 else " "
		lines.append(line)
		var next := PackedByteArray()
		next.resize(57)
		for i: int in 57:
			var left := cells[i - 1] if i > 0 else 0
			var right := cells[i + 1] if i < 56 else 0
			next[i] = left ^ (cells[i] | right)
		cells = next
	return lines


static func _moon() -> Array:
	var now := Time.get_unix_time_from_system()
	var age := fposmod(now / 86400.0 - 10962.76, 29.530588) # Days since the new moon of January 6, 2000
	var part := age / 29.530588
	var names: Array[String] = ["NEW", "WAXING CRESCENT", "FIRST QUARTER", "WAXING GIBBOUS", "FULL", "WANING GIBBOUS", "LAST QUARTER", "WANING CRESCENT"]
	var lines: Array = ["TONIGHT: %s" % names[int(part * 8.0 + 0.5) % 8], "AGE %d DAYS" % int(age), ""]
	for y: int in range(-7, 8):
		var half := sqrt(maxf(1.0 - pow(y / 7.5, 2.0), 0.0))
		var line := "        "
		for x: int in range(-16, 17):
			var at := x / 16.5
			var lit := absf(at) <= half
			var edge := half * cos(part * TAU)
			if lit:
				lit = at > edge if part < 0.5 else at < -edge
			line += "#" if lit else "." if absf(at) <= half else " "
		lines.append(line)
	lines.append_array(["", "NOBODY ON IT, AS OF 1962."])
	return lines


## The staff's best guess.
static func _visitor() -> Array:
	return ["FORECAST FOR ONE VISITOR", "", "   WILL COME BY ELEVATOR          100 PCT", "   WILL COME ALONE                 97 PCT", "   WILL PRESS EVERY BUTTON         94 PCT", "   WILL SIT IN BOTH CHAIRS         91 PCT",
			"   WILL FEED A CARD TO THIS        88 PCT", "   WILL READ THIS LINE             88 PCT", "   WILL READ IT AGAIN              61 PCT", "   WILL SAY WHAT IT WANTS           2 PCT", "",
			"CONFIDENCE IN THIS FORECAST        88 PCT", "", "DO NOT MENTION THE FORECAST TO IT."]


static func _banner(text: String) -> Array:
	var lines: Array = []
	for start: int in range(0, mini(text.length(), 27), 9):
		for row: int in 5:
			var line := ""
			for letter: String in text.substr(start, 9):
				var shape: Array = FONT.get(letter, [".....", ".....", ".....", ".....", "....."])
				line += String(shape[row]).replace(".", " ").replace("#", "*") + " "
			lines.append(line)
		lines.append("")
	return lines
