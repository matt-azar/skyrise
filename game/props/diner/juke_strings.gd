class_name DinerJukeStrings
extends Prop
## What the bass and the guitar share: they know the chord the record is on, so nobody has to.

const SOUND := DinerJukeRecords.SOUND

var _box: DinerJukeBox


func _find_box() -> void:
	FloorManager.when_complete(func() -> void: _box = DinerJukeBox.of(self))


## The chord that is playing now, or empty when nothing is.
func chord_now() -> String:
	return DinerJukeRecords.chord_at(_box.current, _box.beat_now()) if _box != null and _box.is_playing() else ""


## Plays a sound recorded on an open A, so many half steps higher or lower.
func pluck(id: String, half_steps: int, at: Vector3, volume_db: float) -> void:
	sound(SOUND + id, at, volume_db, pow(2.0, half_steps / 12.0))


## The nearest way to a root from A: up to a fifth down, or a tritone up.
func root_step(chord: String) -> int:
	var root := DinerJukeRecords.root_of(chord)
	return root - 12 if root > 6 else root
