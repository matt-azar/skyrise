class_name Chip8
## The CHIP-8, a tiny imaginary computer from 1977 that people still write
## games for. It has 4 KB of memory, 16 keys and 64 by 32 dots.
##
## Where old machines disagreed, this follows Octo, the tool the bundled games
## were written with.

const WIDE := 64
const HIGH := 32
const START := 0x200
const DIGITS: Array[int] = [
	0xF0, 0x90, 0x90, 0x90, 0xF0, 0x20, 0x60, 0x20, 0x20, 0x70, 0xF0, 0x10, 0xF0, 0x80, 0xF0,
	0xF0, 0x10, 0xF0, 0x10, 0xF0, 0x90, 0x90, 0xF0, 0x10, 0x10, 0xF0, 0x80, 0xF0, 0x10, 0xF0,
	0xF0, 0x80, 0xF0, 0x90, 0xF0, 0xF0, 0x10, 0x20, 0x40, 0x40, 0xF0, 0x90, 0xF0, 0x90, 0xF0,
	0xF0, 0x90, 0xF0, 0x10, 0xF0, 0xF0, 0x90, 0xF0, 0x90, 0x90, 0xE0, 0x90, 0xE0, 0x90, 0xE0,
	0xF0, 0x80, 0x80, 0x80, 0xF0, 0xE0, 0x90, 0x90, 0x90, 0xE0, 0xF0, 0x80, 0xF0, 0x80, 0xF0,
	0xF0, 0x80, 0xF0, 0x80, 0x80,
]

var dots := PackedByteArray()
## Which of the 16 keys are down.
var keys := PackedByteArray()
var buzzer := 0
var delay := 0
## True once the program has stopped, by looping on the spot or by a mistake.
var halted := false
## An instruction this machine does not have, or 0.
var unknown := 0

var registers := PackedByteArray()
var index := 0
var counter := START
var memory := PackedByteArray()

var _calls: Array[int] = []
var _waiting := -1 # The register that gets the next key pressed.
var _keys_before := PackedByteArray()


func _init(program: PackedByteArray) -> void:
	memory.append_array(PackedByteArray(DIGITS))
	memory.resize(START)
	memory.append_array(program)
	memory.resize(4096)
	registers.resize(16)
	keys.resize(16)
	_keys_before.resize(16)
	dots.resize(WIDE * HIGH)


## Runs a sixtieth of a second.
func frame(instructions: int) -> void:
	delay = maxi(delay - 1, 0)
	buzzer = maxi(buzzer - 1, 0)
	if _waiting >= 0:
		for key: int in 16:
			if keys[key] and not _keys_before[key]:
				registers[_waiting] = key
				_waiting = -1
				break
	_keys_before = keys.duplicate()
	for i: int in instructions:
		if halted or _waiting >= 0:
			return
		step()


func step() -> void:
	var high := memory[counter & 0xFFF]
	var low := memory[(counter + 1) & 0xFFF]
	var x := high & 0xF
	var y := low >> 4
	var address := x << 8 | low
	counter += 2
	match high >> 4:
		0x0:
			if address == 0x0E0:
				dots.fill(0)
			elif address == 0x0EE and not _calls.is_empty():
				counter = _calls.pop_back()
			else:
				_stop(high << 8 | low)
		0x1:
			if address == counter - 2:
				halted = true
			counter = address
		0x2:
			_calls.append(counter)
			counter = address
		0x3:
			if registers[x] == low:
				counter += 2
		0x4:
			if registers[x] != low:
				counter += 2
		0x5:
			if registers[x] == registers[y]:
				counter += 2
		0x6:
			registers[x] = low
		0x7:
			registers[x] = (registers[x] + low) & 0xFF
		0x8:
			_calculate(x, y, low & 0xF)
		0x9:
			if registers[x] != registers[y]:
				counter += 2
		0xA:
			index = address
		0xB:
			counter = address + registers[0]
		0xC:
			registers[x] = randi() & low
		0xD:
			_draw_sprite(registers[x], registers[y], low & 0xF)
		0xE:
			if low == 0x9E:
				if keys[registers[x] & 0xF]:
					counter += 2
			elif low == 0xA1:
				if not keys[registers[x] & 0xF]:
					counter += 2
			else:
				_stop(high << 8 | low)
		0xF:
			_manage(x, low)


func _calculate(x: int, y: int, what: int) -> void:
	var a := registers[x]
	var b := registers[y]
	# The flag is written last, so it wins when x is 15.
	match what:
		0x0:
			registers[x] = b
		0x1:
			registers[x] = a | b
		0x2:
			registers[x] = a & b
		0x3:
			registers[x] = a ^ b
		0x4:
			registers[x] = (a + b) & 0xFF
			registers[15] = 1 if a + b > 0xFF else 0
		0x5:
			registers[x] = (a - b) & 0xFF
			registers[15] = 1 if a >= b else 0
		0x6:
			registers[x] = b >> 1
			registers[15] = b & 1
		0x7:
			registers[x] = (b - a) & 0xFF
			registers[15] = 1 if b >= a else 0
		0xE:
			registers[x] = (b << 1) & 0xFF
			registers[15] = b >> 7
		_:
			_stop(0x8000 | x << 8 | y << 4 | what)


func _manage(x: int, what: int) -> void:
	match what:
		0x07:
			registers[x] = delay
		0x0A:
			_waiting = x
		0x15:
			delay = registers[x]
		0x18:
			buzzer = registers[x]
		0x1E:
			index = (index + registers[x]) & 0xFFFF
		0x29:
			index = (registers[x] & 0xF) * 5
		0x33:
			memory[index & 0xFFF] = registers[x] / 100
			memory[(index + 1) & 0xFFF] = registers[x] / 10 % 10
			memory[(index + 2) & 0xFFF] = registers[x] % 10
		0x55:
			for i: int in x + 1:
				memory[(index + i) & 0xFFF] = registers[i]
			index += x + 1
		0x65:
			for i: int in x + 1:
				registers[i] = memory[(index + i) & 0xFFF]
			index += x + 1
		_:
			_stop(0xF000 | x << 8 | what)


func _draw_sprite(left: int, top: int, rows: int) -> void:
	var hit := 0
	for row: int in rows:
		var line := memory[(index + row) & 0xFFF]
		if line == 0:
			continue
		var start := (top + row) % HIGH * WIDE
		for column: int in 8:
			if line & (0x80 >> column):
				var place := start + (left + column) % WIDE
				if dots[place]:
					hit = 1
					dots[place] = 0
				else:
					dots[place] = 1
	registers[15] = hit


func _stop(instruction: int) -> void:
	unknown = instruction
	halted = true
