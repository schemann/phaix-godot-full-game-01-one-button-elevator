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
const MONSTER := preload("monster.tres")

var kind := "S" ## S is a survivor, M is a monster, D is a monster that looks like a survivor.
var speed := 6.0 ## Meters per second.
var reveal := 9.0 ## Meters before the line where the eyes of a disguise light up.
var inside := false
var shut_out := false ## You pressed the button, and it was still outside.

@onready var animation: AnimationPlayer = $Character/AnimationPlayer
@onready var body: MeshInstance3D = $Character/Root/Skeleton3D/characterMedium
@onready var eyes: Node3D = $Character/Root/Skeleton3D/Head/Eyes
@onready var step_timer: Timer = $StepTimer
@onready var bang_sound: AudioStreamPlayer3D = $BangSound
@onready var eyes_sound: AudioStreamPlayer3D = $EyesSound
@onready var growl_sound: AudioStreamPlayer3D = $GrowlSound

func _ready() -> void:
	animation.play("run/Root|Run", -1, speed / RUN_SPEED)
	step_timer.start(STRIDE / speed)
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = SKINS.pick_random()
	body.material_override = MONSTER if kind == "M" else skin
	eyes.hide()
	if kind == "M":
		_light_eyes()

func _physics_process(delta: float) -> void:
	position.z += speed * delta
	if kind == "D" and not eyes.visible and position.z >= DOOR_LINE - reveal:
		_light_eyes()
	if shut_out and position.z >= DOOR_LINE:
		stop(DOOR_LINE)
		bang_sound.play()
	elif not inside and position.z >= DOOR_LINE:
		inside = true
		entered.emit(self)
	if position.z > GONE:
		queue_free()

func _light_eyes() -> void:
	eyes.show()
	eyes_sound.play()
	growl_sound.play()

func stop(z: float) -> void:
	position.z = z
	set_physics_process(false)
	step_timer.stop()
	animation.play("idle/Root|Idle", 0.1)
