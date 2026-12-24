extends Prop
## Fills shelves with books. Most are only there to be looked at. The ones with
## a paper slip in them come down.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const Book := preload("res://game/props/mall/east16/book.gd")
const SPINES := 40
const COVERS: Array[String] = ["moss", "aunt", "knots", "lobby", "soup", "exits", "late"]

## Each is [from x, to x, height of the board, front z, tallest book, yaw].
@export var rows: Array = []
## Books to read: {"text", "row", "x", "title", and "face" to show the cover}.
@export var reads: Array = []
## Only reached from the ladder.
@export var high := false
@export var shuffle := 1

var _all: MultiMeshInstance3D
var _slips: MultiMeshInstance3D


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = shuffle
	var stock := Stock.new("books")
	var kept: Dictionary[int, Array] = {}
	for read: Dictionary in reads:
		var row := int(read.row)
		if not kept.has(row):
			kept[row] = []
		var half := 0.07 if read.get("face", false) else 0.02
		kept[row].append(Vector2(float(read.x) - half, float(read.x) + half))
	for i: int in rows.size():
		_fill(stock, rows[i], kept.get(i, []), random)
	var slips: Array[Transform3D] = []
	var colors: Array[Color] = []
	var numbers: Array[int] = []
	for read: Dictionary in reads:
		var row: Array = rows[int(read.row)]
		var turn := Basis(Vector3.UP, deg_to_rad(row[5]))
		var shown: bool = read.get("face", false)
		var size := Vector3(0.145, 0.205, 0.028) if shown else Vector3(0.036, minf(0.215, float(row[4])), 0.15)
		var foot := turn * Vector3(0, 0, 1)
		var at := Vector3(read.x, float(row[2]) + size.y / 2, float(row[3])) - foot * (size.z / 2 - 0.022)
		if shown:
			turn = turn * Basis(Vector3.RIGHT, -0.12)
		numbers.append(stock.put(("cover_" if shown else "spine_") + String(read.text), size, at, turn, Color(1, 1, 1, 1)))
		slips.append(Transform3D(turn * Basis.from_scale(Vector3(0.012, 0.05, 0.002) if shown else Vector3(0.002, 0.05, 0.02)), at + Vector3(0.0, size.y / 2 + 0.012, 0) + foot * (0.0 if shown else 0.03)))
		colors.append(Color("#ff6fa8"))
		var book := Book.new()
		book.name = "Book_" + String(read.text)
		book.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(row[5])), at)
		book.set_up("mall_east16/" + String(read.text), String(read.title), Vector3(size.x + 0.03, size.y + 0.03, size.z + 0.03), high)
		add_child(book)
	_all = stock.done(self)
	if not slips.is_empty():
		_slips = Stock.boxes(self, slips, colors)
	for i: int in reads.size():
		var home := _all.multimesh.get_instance_transform(numbers[i])
		var slip := slips[i]
		var number := numbers[i]
		(get_node("Book_" + String(reads[i].text)) as Book).taken.connect(func(gone: bool) -> void:
			var none := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), home.origin)
			_all.multimesh.set_instance_transform(number, none if gone else home)
			_slips.multimesh.set_instance_transform(i, none if gone else slip))


func _fill(stock: Stock, row: Array, kept: Array, random: RandomNumberGenerator) -> void:
	var x := float(row[0])
	var turn := Basis(Vector3.UP, deg_to_rad(row[5]))
	var out := turn * Vector3(0, 0, 1)
	var tall := float(row[4])
	while x < float(row[1]) - 0.06:
		var past := _past(x, 0.05, kept)
		if past > x:
			x = past
			continue
		var luck := random.randf()
		if luck < 0.025 and tall > 0.2 and x + 0.16 < float(row[1]) and _past(x, 0.16, kept) == x: # One facing out.
			var face := Vector3(0.135, 0.19, 0.025)
			stock.put("cover_" + COVERS[random.randi() % COVERS.size()], face, Vector3(x + 0.08, float(row[2]) + face.y / 2, row[3]) - out * 0.02, turn * Basis(Vector3.RIGHT, -0.12))
			x += 0.165
		elif luck < 0.05 and x + 0.24 < float(row[1]) and _past(x, 0.24, kept) == x: # A stack lying down.
			var up := float(row[2])
			for i: int in random.randi_range(2, 4):
				var thick := random.randf_range(0.024, 0.04)
				var long := random.randf_range(0.17, 0.215)
				stock.put("spine_%d" % (random.randi() % SPINES), Vector3(thick, long, 0.14), Vector3(x + 0.115, up + thick / 2, row[3]) - out * 0.075, turn * Basis(Vector3.BACK, PI / 2))
				up += thick
			x += 0.24
		else:
			var size := Vector3(random.randf_range(0.02, 0.046), tall * random.randf_range(0.72, 0.99), random.randf_range(0.13, 0.17))
			var lean := 0.0
			if luck > 0.965:
				lean = 0.16
				x += 0.03
			stock.put("spine_%d" % (random.randi() % SPINES), size, Vector3(x + size.x / 2, float(row[2]) + size.y / 2, row[3]) - out * (size.z / 2 + random.randf_range(0.0, 0.014)), turn * Basis(Vector3.BACK, lean))
			x += size.x + 0.0008 + (0.02 if lean > 0.0 else 0.0)
			if random.randf() < 0.012:
				x += random.randf_range(0.04, 0.12)


## Where the next kept place ends, if something `wide` at x would be in it.
func _past(x: float, wide: float, kept: Array) -> float:
	for span: Vector2 in kept:
		if x + wide > span.x and x < span.y:
			return span.y
	return x
