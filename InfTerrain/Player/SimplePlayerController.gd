extends KinematicBody

export (float, 0.1, 1.0) var mouse_sensitivity: float = 0.5
export var speed: float = 20.0
export (float, 0, 0.95) var smoothing: float = 0.666
export var gravity: float = 8.0
export var floor_angle: float = 0.576 # 33 degrees in radians
export var spawnHeight: float = 10.0
export var deathHeight: float = -20.0
var dir := Vector3.ZERO

# Assigned nodes.
onready var visual_body: Spatial = $Camera
onready var visual_body_target: Spatial = $CamHead
onready var meshInstance: MeshInstance = $MeshInstance

# Variables.
var visual_body_transform_old: Transform

func _init():
	if Engine.physics_jitter_fix != 0: Engine.physics_jitter_fix = 0


func _ready():
	smoothing = 1.0 - smoothing
	set_physics_process(false)
	remove_child(visual_body)
	call_deferred("_moveCamera")
	global_transform.origin.y = spawnHeight
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _moveCamera():
	get_parent().add_child(visual_body)
	set_physics_process(true)


# Controls
func _unhandled_input(event):
	if Input.is_action_just_pressed("ui_toggle_mesh"):
		meshInstance.visible = not meshInstance.visible
	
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
		rotate_y(-event.relative.x * mouse_sensitivity * 0.01)


# Movement
func _physics_process(delta):
	# Store last position
	visual_body_transform_old = visual_body_target.global_transform 
	
	var velocity = dir.normalized() *speed + Vector3.DOWN*gravity
	move_and_slide(velocity, Vector3.UP, true, 4, floor_angle)
	# Fix endless fall
	if global_transform.origin.y < deathHeight:
		global_transform.origin.y = spawnHeight


func _process(delta):
	# Physics fraction
	var new_transform: Transform = visual_body_transform_old.interpolate_with(
		visual_body_target.global_transform,
		Engine.get_physics_interpolation_fraction()
	)

	# Smoothing
	visual_body.global_transform = visual_body.global_transform.interpolate_with(
		new_transform,
		smoothing
	)
	
