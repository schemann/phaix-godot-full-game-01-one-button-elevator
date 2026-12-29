extends Node3D
## The corridor behind the doors. Its second lamp is broken: it is dark, and now and then it lights up for a moment.

const Lamp := preload("lamp.gd")
const FLICKER_MIN := 0.2 ## Seconds between two switches of the lamp, at least. Faster flashes can trigger seizures.
const FLICKER_MAX := 0.5 ## The same, at most.

var until_switch := 0.3 ## Seconds until the lamp switches again.
var lit := true

@onready var lamp: Lamp = $Lamp2

func _process(delta: float) -> void:
	until_switch -= delta
	if until_switch > 0.0:
		return
	lit = not lit
	lamp.set_on(lit)
	until_switch = randf_range(FLICKER_MIN, FLICKER_MAX) if lit else randf_range(1.0, 4.0)
