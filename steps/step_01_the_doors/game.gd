extends Node3D
## The whole game is one loop: the doors open, you press the button, the doors close, and you ride down.

const Elevator := preload("elevator.gd")

@onready var elevator: Elevator = $Elevator
@onready var close_button: Button = $HUD/CloseButton

func _ready() -> void:
	close_button.grab_focus()
	while true:
		await elevator.open()
		await close_button.pressed
		await elevator.close()
		await elevator.ride()
