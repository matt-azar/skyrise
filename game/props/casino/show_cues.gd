class_name CasinoShowCues
extends Object
## The midnight show, cue by cue. The times come from the recording casino_show_revue, which
## tools/audio/casino_show.py makes: change both together.

const LEVERS: Array[String] = ["CURTAIN", "LIGHTS", "SCENERY", "WIRES", "STAGE", "COMET"]
## Name, when it starts, seconds in a bar, when it ends.
const NUMBERS: Array[Array] = [
	["Open All Night", 8.6, 240.0 / 168.0, 62.9],
	["Perihelion", 67.0, 240.0 / 76.0, 123.9],
	["Till It Comes Back", 128.4, 240.0 / 176.0, 184.6]]
const LENGTH := 190.0
const SPOT_ON := 0.4 ## Seconds either way.
const GOOD := 1.3
## Number (-1 for the overture, in seconds), bar, lever, what the stage does, and what the sheet says.
const SHEET: Array[Array] = [
	[-1, 3.0, 1, "lights:gold", "Gold, on the fanfare"],
	[0, 0, 0, "curtain:open", "Curtain up, on the downbeat"],
	[0, 4, 3, "wires:gowns", "Gowns in, as the saxes start"],
	[0, 8, 4, "stage:turn", "Turntable. The boys go round"],
	[0, 12, 1, "lights:coral", "Coral, when the brass answers"],
	[0, 16, 3, "wires:hats", "Headdresses down"],
	[0, 20, 2, "scenery:heavens", "Fly the desert out for the stars"],
	[0, 24, 1, "lights:teal", "Blue and green"],
	[0, 28, 4, "stage:fast", "Turntable to fast"],
	[0, 33, 3, "wires:kick", "Kick line"],
	[0, 37, 1, "lights:full", "Everything, on the last chord"],
	[1, 0, 3, "wires:clear", "Gowns out. Let them breathe"],
	[1, 1, 1, "lights:single", "One white spot"],
	[1, 2, 4, "stage:microphone", "Microphone up. She comes in here"],
	[1, 4, 3, "wires:dinah", "The gown, slowly"],
	[1, 8, 2, "scenery:desert", "Desert in, behind her"],
	[1, 10, 1, "lights:dusk", "Dusk, on the high note"],
	[1, 14, 3, "wires:bow", "She bows"],
	[1, 16, 0, "curtain:close", "Curtain, on the last word"],
	[2, 0, 1, "lights:red", "Red, with the drums"],
	[2, 4, 0, "curtain:open", "Curtain up, on the bass"],
	[2, 8, 3, "wires:gowns", "Gowns in"],
	[2, 12, 4, "stage:fast", "Turntable to fast"],
	[2, 16, 2, "scenery:heavens", "Desert out. Stars"],
	[2, 20, 5, "comet:come", "The comet, on the big tune"],
	[2, 24, 1, "lights:chase", "Chase the bulbs"],
	[2, 28, 3, "wires:kick", "Hats and heels"],
	[2, 32, 5, "comet:burn", "Burn it"],
	[2, 36, 1, "lights:full", "Everything there is"],
	[2, 40.8, 0, "curtain:close", "Curtain, on the button"]]


static func time_of(cue: int) -> float:
	var line := SHEET[cue]
	if int(line[0]) < 0:
		return float(line[1])
	var number := NUMBERS[int(line[0])]
	return float(number[1]) + float(line[1]) * float(number[2])


## Which number is playing at a time, or -1 between them.
static func number_at(clock: float) -> int:
	for i: int in NUMBERS.size():
		if clock >= float(NUMBERS[i][1]) and clock < float(NUMBERS[i][3]):
			return i
	return -1


## Beats since the number began, or in a slow four if none is on.
static func beat_at(clock: float) -> float:
	var number := number_at(clock)
	return (clock - float(NUMBERS[number][1])) / float(NUMBERS[number][2]) * 4.0 if number >= 0 else clock * 1.6
