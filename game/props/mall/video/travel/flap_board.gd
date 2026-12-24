extends "res://game/props/mall/video/shop.gd"
## The departures board. Every letter turns over by itself, and the whole board
## rattles to new places now and then, or when somebody asks it to.

const ROWS := 8
const PLACE := 16
const GATE := 3
const NOTE := 13
const ACROSS := PLACE + GATE + NOTE + 6 # With the hour in front.
const LETTERS := " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,:'-"
const ONE := Vector2(30, 54)
const EVERY := 38.0
const TICK := 0.045

@export var size := Vector2(3.5, 1.5)

var _now: PackedByteArray = []
var _wanted: PackedByteArray = []
var _late: PackedByteArray = [] # Ticks each letter waits before it starts.
var _sheet: SubViewport
var _left := 6.0
var _tick := 0.0
var _turning := false
var _first := 0
var _all: Array = []
var _rattle: AudioStreamPlayer3D
## Set by a ticket to this very building, which then shows in the third row.
var _here := false


func _ready() -> void:
	_all = Building.read_json("res://data/mall_travel.json").flaps
	_now.resize(ROWS * ACROSS)
	_wanted.resize(ROWS * ACROSS)
	_late.resize(ROWS * ACROSS)
	_sheet = canvas(Vector2i(int(ONE.x) * ACROSS + 40, int(ONE.y) * ROWS + 110), size, Vector3(0, 0, 0.032), _paint, 0.5)
	_rattle = loop("loop_mall_v_flaps", Vector3.ZERO, -4.0, 16.0)
	handle("Next departures", Vector3(size.x, size.y, 0.1), Vector3(0, 0, 0.04), func(_player: Player) -> void: change())
	_fill()
	_now = _wanted.duplicate()
	add_to_group(&"mall_flap_board")


func row_text(row: int) -> String:
	var text := ""
	for i: int in ACROSS:
		text += LETTERS[_wanted[row * ACROSS + i]]
	return text


func is_turning() -> bool:
	return _turning


## Adds this building to the board.
func arrive_here() -> void:
	_here = true
	_start()


func change() -> void:
	_here = false
	_first = (_first + ROWS - 1) % _all.size()
	_start()


func _start() -> void:
	_fill()
	for i: int in _late.size():
		_late[i] = randi() % 8 + (i / ACROSS) * 3
	_turning = true
	_left = EVERY
	_rattle.play(randf())


func _fill() -> void:
	var clock := Time.get_time_dict_from_system()
	var minutes := int(clock.hour) * 60 + int(clock.minute)
	for row: int in ROWS:
		var text := ""
		if _here and row == 2:
			text = "NOW   " + "SKYRISE".rpad(PLACE) + "17 " + "ARRIVED"
		else:
			var parts := String(_all[(_first + row) % _all.size()]).split("|")
			minutes += 7 + (row * 13 + _first) % 19
			text = "%02d:%02d " % [minutes / 60 % 24, minutes % 60] + parts[0].left(PLACE - 1).rpad(PLACE) + parts[1].rpad(GATE) + parts[2]
		text = text.rpad(ACROSS)
		for i: int in ACROSS:
			_wanted[row * ACROSS + i] = maxi(LETTERS.find(text[i]), 0)


func _process(delta: float) -> void:
	if not is_near(13.0):
		if _turning:
			_now = _wanted.duplicate()
			_stop()
		return
	if not _turning:
		_left -= delta
		if _left <= 0.0 and not _here:
			change()
		return
	_tick += delta
	if _tick < TICK:
		return
	_tick = 0.0
	var moving := 0
	for i: int in _now.size():
		if _late[i] > 0:
			_late[i] -= 1
			moving += 1
		elif _now[i] != _wanted[i]:
			_now[i] = (_now[i] + 1) % LETTERS.length()
			moving += 1
	_rattle.volume_db = linear_to_db(clampf(moving / 90.0, 0.05, 1.0)) - 4.0
	if moving == 0:
		_stop()
	repaint(_sheet)


func _stop() -> void:
	_turning = false
	_rattle.stop()
	repaint(_sheet)


func _paint(on: CanvasItem) -> void:
	var all := Rect2(Vector2.ZERO, _sheet.size)
	on.draw_rect(all, Color("16171c"))
	Art.write(on, "DEPARTURES", "bold", 70, Vector2(190, 48), Color("f0b040"))
	for head: Array in [["TIME", 0], ["TO", 6], ["GATE", 6 + PLACE - 1], ["REMARKS", 6 + PLACE + GATE]]:
		on.draw_string(Lettering.font("sign"), Vector2(20 + float(head[1]) * ONE.x + 4, 98), head[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("b8ae98"))
	var font := Lettering.font("sign")
	for i: int in _now.size():
		var corner := Vector2(20 + (i % ACROSS) * ONE.x, 106 + (i / ACROSS) * ONE.y)
		var turning := _now[i] != _wanted[i]
		on.draw_rect(Rect2(corner + Vector2(1.5, 2), ONE - Vector2(3, 6)), Color("26282f") if not turning else Color("33363e"))
		var letter := LETTERS[_now[i]]
		if letter != " ":
			var wide := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
			on.draw_string(font, corner + Vector2((ONE.x - wide) / 2.0, 40), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 38,
					Color("f0b040") if i % ACROSS < 5 else Color("f4ecd8"))
		on.draw_rect(Rect2(corner + Vector2(1.5, 25), Vector2(ONE.x - 3, 1.6)), Color("101116"))
