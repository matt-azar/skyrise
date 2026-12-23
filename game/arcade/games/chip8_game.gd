extends ArcadeGame
## Any of the public domain CHIP-8 games. Machines in data/arcade.json name
## the program, its speed and its colors.
##
## These programs keep no score this game could read, so they have no table.

const KEYS: Dictionary[StringName, int] = {&"forward": 5, &"left": 7, &"back": 8, &"right": 9}
const FIRE_KEY := 6
const EXTRA_KEY := 4
const PREVIEW_TICKS := 90
const DOT := 5
const CORNER := Vector2(0, 40)

var program := ""
var speed := 10
var on_color := Color.WHITE
var off_color := Color.BLACK

var _machine: Chip8
var _preview: Chip8
var _glow := PackedByteArray()


func _setup() -> void:
	size = Vector2i(320, 240)
	paper = Color("08080c")
	par = 0
	_glow.resize(Chip8.WIDE * Chip8.HIGH)
	# The title page shows the program's own opening picture.
	_preview = Chip8.new(_program_bytes())
	for i: int in PREVIEW_TICKS:
		_preview.frame(mini(speed, 60))


func _start() -> void:
	_machine = Chip8.new(_program_bytes())
	_glow.fill(0)


func _program_bytes() -> PackedByteArray:
	return FileAccess.get_file_as_bytes("res://game/arcade/roms/%s.ch8" % program)


func _tick() -> void:
	if _machine.halted:
		finish_game()
		return
	for action: StringName in KEYS:
		_machine.keys[KEYS[action]] = int(Input.is_action_pressed(action))
	_machine.keys[FIRE_KEY] = int(fire)
	_machine.keys[EXTRA_KEY] = int(Input.is_action_pressed(&"extra"))
	var quiet := _machine.buzzer == 0
	_machine.frame(speed)
	if quiet and _machine.buzzer > 0:
		sound(ArcadeSound.tone(440, 440, clampf(_machine.buzzer / 60.0, 0.05, 1.0), ArcadeSound.Wave.SQUARE, 0.35))
	# Dots fade like phosphor, which steadies games that redraw by blinking.
	for i: int in _glow.size():
		_glow[i] = 255 if _machine.dots[i] else _glow[i] * 5 / 8


func _paint() -> void:
	draw_rect(Rect2(CORNER, Vector2(Chip8.WIDE, Chip8.HIGH) * DOT), off_color)
	# One rectangle for each run of equal dots.
	for y: int in Chip8.HIGH:
		var x := 0
		while x < Chip8.WIDE:
			var glow := _glow[y * Chip8.WIDE + x]
			var from := x
			while x < Chip8.WIDE and _glow[y * Chip8.WIDE + x] == glow:
				x += 1
			if glow > 8:
				draw_rect(Rect2(CORNER + Vector2(from, y) * DOT, Vector2((x - from) * DOT, DOT)),
						off_color.lerp(on_color, glow / 255.0))
	text(title, Vector2(160, 16), ink, 1, 0.5)
	for i: int in controls.size():
		text(controls[i], Vector2(160, 210 + i * 11), Color("8f9bb8"), 1, 0.5)


func _paint_title() -> void:
	var small := Rect2(80, 100, 160, 80)
	draw_rect(small.grow(5), on_color.lerp(off_color, 0.5))
	draw_rect(small.grow(3), off_color)
	for i: int in _preview.dots.size():
		if _preview.dots[i]:
			draw_rect(Rect2(small.position + Vector2(i % Chip8.WIDE, i / Chip8.WIDE) * 2.5, Vector2(2.5, 2.5)), on_color)
