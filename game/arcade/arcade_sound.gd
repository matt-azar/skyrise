class_name ArcadeSound
## Makes the arcade's beeps from arithmetic, so the game carries no recordings.

enum Wave {SQUARE, TRIANGLE, SAW, NOISE}

const RATE := 22050

static var _made: Dictionary[String, AudioStreamWAV] = {}


## A tone sliding between two pitches in hertz and fading out.
static func tone(from: float, to: float, seconds: float, wave := Wave.SQUARE, volume := 0.5) -> AudioStreamWAV:
	return tune([[from, to, seconds]], wave, volume)


## Several tones in a row. Each is [from, to, seconds], and 0 hertz is a rest.
static func tune(notes: Array, wave := Wave.SQUARE, volume := 0.5) -> AudioStreamWAV:
	var key := "%s %d %.2f" % [notes, wave, volume]
	if not _made.has(key):
		var samples := PackedFloat32Array()
		for note: Array in notes:
			_add_note(samples, note[0], note[1], note[2], wave, volume)
		_made[key] = _stream(samples)
	return _made[key]


## An endless hum, for engines. Change its pitch while it plays.
static func hum(pitch: float, wave := Wave.SAW, volume := 0.3) -> AudioStreamWAV:
	var key := "hum %.1f %d %.2f" % [pitch, wave, volume]
	if not _made.has(key):
		var cycle := roundi(RATE / pitch)
		var samples := PackedFloat32Array()
		for i: int in cycle * 8:
			samples.append(_shape(fposmod(float(i) / cycle, 1.0), wave) * volume)
		var stream := _stream(samples)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = samples.size()
		_made[key] = stream
	return _made[key]


static func _add_note(samples: PackedFloat32Array, from: float, to: float, seconds: float, wave: Wave,
		volume: float) -> void:
	var count := int(seconds * RATE)
	var phase := 0.0
	var held := 0.0
	for i: int in count:
		var along := float(i) / count
		var pitch := lerpf(from, to, along)
		phase += pitch / RATE
		if wave == Wave.NOISE:
			if phase >= 1.0:
				held = randf_range(-1.0, 1.0)
		else:
			held = _shape(fposmod(phase, 1.0), wave) if pitch > 0.0 else 0.0
		phase = fposmod(phase, 1.0)
		var fade := minf(i / 60.0, 1.0) * (1.0 - along) ** 1.2 # Starts softly, to avoid a click.
		samples.append(held * fade * volume)


static func _shape(phase: float, wave: Wave) -> float:
	match wave:
		Wave.TRIANGLE:
			return absf(phase * 4.0 - 2.0) - 1.0
		Wave.SAW:
			return phase * 2.0 - 1.0
		_:
			return 0.7 if phase < 0.5 else -0.7


static func _stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	return stream
