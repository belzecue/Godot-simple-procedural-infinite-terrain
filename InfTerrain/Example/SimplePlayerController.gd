extends KinematicBody

export var mouse_sensitivity: float = 0.005
export var speed: float = 20.0
export var gravity: float = 8.0
export var spawnHeight: float = 10.0
export var deathHeight: float = -20.0
var dir := Vector3.ZERO

func _ready():
	global_transform.origin.y = spawnHeight
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

# Controls
func _unhandled_input(event):
	# WASD
	#axis = Vector2.ZERO
	dir = Vector3.ZERO
	var basis: Basis = transform.basis
	if Input.is_action_pressed("ui_up"):
		dir += -basis.z
	if Input.is_action_pressed("ui_down"):
		dir += basis.z
	if Input.is_action_pressed("ui_left"):
		dir += -basis.x
	if Input.is_action_pressed("ui_right"):
		dir += basis.x
	
	# Mouse rotation
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)

# Movement
func _physics_process(delta):
	var velocity = dir.normalized() *speed + Vector3.DOWN*gravity
	move_and_slide(velocity, Vector3.UP)
	# Fix endless fall
	if global_transform.origin.y < deathHeight:
		global_transform.origin.y = spawnHeight
