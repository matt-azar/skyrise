class_name CathedralPipesTone
## Works out how a pipe sounds from how it was voiced: how high its mouth is cut, how many nicks are on its
## languid, and how much wind it gets.

const RATE := 22050
const PITCH := 262 # Middle C. A whole number, so that one second repeats without a seam.
const TABLE := 1024

const LOWEST_CUT := 0.14 # The mouth's height as part of its width
const HIGHEST_CUT := 0.5
const MOST_NICKS := 12


## How hard the wind drives the mouth. Around 1 is right, over 1.9 it jumps up, under 0.45 it only sighs.
static func drive(cut: float, wind: float) -> float:
	return (wind / 75.0) / (cut / 0.24)


static func character(cut: float, nicks: int, wind: float) -> String:
	var push := drive(cut, wind)
	if push > 1.9:
		return "screamer"
	if push < 0.45:
		return "sigh"
	if nicks > 9:
		return "soap"
	if cut < 0.19:
		return "string"
	if cut < 0.3:
		return "principal" if nicks >= 3 else "cough"
	return "flute"


const SAYS: Dictionary[String, String] = {
	"screamer": "It screams an octave high. Too much wind for so low a mouth.",
	"sigh": "It only sighs. The mouth is too high for this wind.",
	"soap": "Too many nicks. Smooth as soap, and about as interesting.",
	"string": "Thin and bright. A string, or nearly.",
	"principal": "A principal. Round, clear and sure of itself.",
	"cough": "A principal, but it coughs before it speaks. A few nicks would settle it.",
	"flute": "A flute. Soft, and a little sleepy.",
}


## A second of the pipe, to be repeated.
static func steady(cut: float, nicks: int, wind: float) -> AudioStreamWAV:
	var push := drive(cut, wind)
	var steep := 0.75 + 5.5 * (cut - LOWEST_CUT) + 0.5 * nicks / MOST_NICKS - 0.35 * (clampf(push, 0.4, 1.9) - 1.0)
	var table := PackedFloat32Array()
	table.resize(TABLE)
	var most := 0.001
	for i: int in TABLE:
		var level := 0.0
		for k: int in range(1, 15):
			var loud := pow(k, -steep * 1.35)
			if push > 1.9 and k % 2 == 1: # Only every second partial is left: an octave up.
				loud *= 0.06
			level += sin(TAU * k * i / TABLE + k * 1.7) * loud
		table[i] = level
		most = maxf(most, absf(level))
	var speaks := smoothstep(0.38, 0.6, push)
	var breath := (0.03 + 0.16 * cut + 0.05 * (1.0 - float(nicks) / MOST_NICKS)) * (1.0 + 2.0 * (1.0 - speaks))
	var bytes := PackedByteArray()
	bytes.resize(RATE * 2)
	var last := 0.0
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i: int in RATE:
		last = last * 0.55 + dice.randf_range(-1.0, 1.0) * 0.45
		var level := table[int(float(i) * PITCH / RATE * TABLE) % TABLE] / most * 0.55 * speaks + last * breath
		bytes.encode_s16(i * 2, int(clampf(level, -1.0, 1.0) * 30000.0))
	var made := AudioStreamWAV.new()
	made.format = AudioStreamWAV.FORMAT_16_BITS
	made.mix_rate = RATE
	made.loop_mode = AudioStreamWAV.LOOP_FORWARD
	made.loop_end = RATE
	made.data = bytes
	return made
