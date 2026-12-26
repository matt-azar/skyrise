class_name Held
extends Node3D
## Something small the player can pick up, use and put down. Add meshes to it
## with the origin at the middle of its underside, then `Hands.of(player).take`.

## What it is, for things that want one: "plate", "room_key:7".
var id: StringName
## Shown to the player, such as "Paper cup".
var title := ""
## What using it does, such as "Drink". Empty if it does nothing by itself.
var verb := ""
## Called with the player when it is used.
var on_use := Callable()
## Anything the item needs to remember.
var data: Dictionary = {}
## How big it is, for falling and for picking up again.
var size := Vector3(0.12, 0.12, 0.12)
## Where it sits in front of the eyes.
var pose := Transform3D(Basis.IDENTITY, Vector3(0.2, -0.3, -0.5))
var mass := 0.3
## A kind from Stuff.KINDS, if its name doesn't say it well enough.
var made_of: StringName
## Using it throws it in a way of its own, so holding Q does the same.
var own_throw := false
## Never breaks, because something on its floor waits for it.
var precious := false


func _init(new_id: StringName = &"", new_title := "", new_size := Vector3.ONE * 0.12) -> void:
	id = new_id
	title = new_title
	size = new_size
	name = "Held"
