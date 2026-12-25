class_name CathedralOrganRank
extends Resource
## The recorded pipes of one rank of the great organ, or of several stops together.
## tools/audio/cathedral_organ.py makes them.

## The key each pipe was made for, going up.
@export var keys: PackedInt32Array
## What brings each pipe to its own loudness, in decibels.
@export var gains: PackedFloat32Array
@export var pipes: Array[AudioStreamWAV]


## Which pipe is nearest to a key.
func pipe_for(key: int) -> int:
	return clampi(roundi((key - keys[0]) / 4.0), 0, keys.size() - 1)


func highest() -> int:
	return keys[keys.size() - 1] + 3
