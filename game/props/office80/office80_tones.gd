class_name Office80Tones
## The two-tone sounds of push-button telephones, made from arithmetic.

const RATE := 16000
const LOW: Array[int] = [697, 770, 852, 941]
const HIGH: Array[int] = [1209, 1336, 1477]
const PAD := "123456789*0#"

static var _made: Dictionary[String, AudioStreamWAV] = {}


static func key(digit: String) -> AudioStreamWAV:
	if not _made.has(digit):
		var place := PAD.find(digit)
		var count := int(RATE * 0.17)
		var bytes := PackedByteArray()
		bytes.resize(count * 2)
		for i: int in count:
			var time := float(i) / RATE
			var loud := minf(minf(time, 0.17 - time) / 0.004, 1.0) * 0.28
			var level := (sin(TAU * LOW[place / 3] * time) + sin(TAU * HIGH[place % 3] * time)) * loud
			bytes.encode_s16(i * 2, int(level * 32767))
		var tone := AudioStreamWAV.new()
		tone.format = AudioStreamWAV.FORMAT_16_BITS
		tone.mix_rate = RATE
		tone.data = bytes
		_made[digit] = tone
	return _made[digit]
