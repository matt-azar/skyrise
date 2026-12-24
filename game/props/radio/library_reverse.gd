class_name LibraryReverse
extends AudioStreamPlayer3D
## Plays a recording backward while someone turns the record by hand. It decodes
## a little at a time and hands it over the wrong way round.

const CHUNK := 2048

## Where in the recording the needle is, in seconds.
var at := 0.0

var _source: AudioStreamPlayback
var _out: AudioStreamGeneratorPlayback


func begin(from: AudioStream, seconds: float) -> void:
	at = seconds
	_source = from.instantiate_playback() if from != null else null
	if _source == null:
		return
	_source.start(at)
	var tape := AudioStreamGenerator.new()
	tape.mix_rate = AudioServer.get_mix_rate()
	tape.buffer_length = 0.12
	stream = tape
	play()
	_out = get_stream_playback() as AudioStreamGeneratorPlayback


## Turns the record back for one frame, `speed` times as fast as it plays.
func turn_back(delta: float, speed: float) -> void:
	if _out == null or _source == null:
		at = maxf(at - delta * speed, 0.0)
		return
	var seconds := CHUNK * speed / AudioServer.get_mix_rate()
	while _out.can_push_buffer(CHUNK) and at > 0.0:
		at = maxf(at - seconds, 0.0)
		_source.seek(at)
		var piece := _source.mix_audio(speed, CHUNK)
		piece.reverse()
		_out.push_buffer(piece)


func finish() -> void:
	stop()
	_out = null
	_source = null
