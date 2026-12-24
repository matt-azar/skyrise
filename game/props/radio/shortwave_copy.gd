class_name RadioCopy
extends AudioStreamPlayer3D
## Plays whatever the station is playing, some seconds late or early.


## Keeps up with the broadcast. Returns false if there is nothing to follow.
## `carrier_needed` is false for things that hear the station even when it is
## off the air. `channel` picks one channel instead, on the air or not.
func follow(air: RadioAir, delay := 0.0, carrier_needed := true, channel := -1) -> bool:
	var source := _source(air, carrier_needed, channel)
	if source == null:
		if playing:
			stop()
		return false
	var wanted := source.get_playback_position() - delay * source.pitch_scale
	var length := source.stream.get_length()
	if wanted < 0.0: # Not yet.
		return true
	if length > 0.0 and wanted >= length - 0.05:
		if stream != source.stream and playing:
			stop()
		return true
	pitch_scale = source.pitch_scale
	if stream != source.stream or not playing or absf(get_playback_position() - wanted) > 0.4:
		stream = source.stream
		play(wanted)
	return true


static func _source(air: RadioAir, carrier_needed: bool, channel: int) -> AudioStreamPlayer3D:
	if air == null or (carrier_needed and not air.carrier):
		return null
	var found: AudioStreamPlayer3D = null
	for each: int in RadioAir.Channel.size():
		if channel >= 0 and each != channel:
			continue
		if channel < 0 and not (air.switches[each] and air.faders[each] * air.master > RadioAir.AUDIBLE):
			continue
		for one: AudioStreamPlayer3D in [air.speaker(each), air.voice(each)]:
			if one.playing and one.stream != null and (found == null or one is Voice):
				found = one
	return found
