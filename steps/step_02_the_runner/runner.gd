extends Node3D
## A runner comes down the corridor to the elevator, in a straight line. So one number says where it is: position.z.

signal entered(runner: Node3D) ## It is in.

const DOOR_LINE := -0.5 ## Past this line it is in. The doors stand at zero, the corridor is on the minus side.
const GONE := 3.0 ## Behind the camera, where nobody sees it.
const RUN_SPEED := 5.0 ## Meters per second at which the run animation looks right.
const STRIDE := 1.67 ## Meters from one footstep to the next.
const SKINS: Array[Texture2D] = [
	preload("res://character/Skins/skaterMaleA.png"),
	preload("res://character/Skins/skaterFemaleA.png"),
	preload("res://character/phaix_skin.png"),
	preload("res://character/Skins/criminalMaleA.png"),
]

var speed := 6.0 ## Meters per second.
var inside := false

@onready var animation: AnimationPlayer = $Character/AnimationPlayer
@onready var body: MeshInstance3D = $Character/Root/Skeleton3D/characterMedium
@onready var step_timer: Timer = $StepTimer

func _ready() -> void:
	animation.play("run/Root|Run", -1, speed / RUN_SPEED)
	step_timer.start(STRIDE / speed)
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = SKINS.pick_random()
	body.material_override = skin

func _physics_process(delta: float) -> void:
	position.z += speed * delta
	if not inside and position.z >= DOOR_LINE:
		inside = true
		entered.emit(self)
	if position.z > GONE:
		queue_free()
