extends Node
export var noise: OpenSimplexNoise

# Returns value in position based on noise (value = texture index)
func get_value(pos):
	var value = noise.get_noise_2dv(pos)
	if value < -0.2:
		return 0
	elif value < -0.1:
		return 1
	elif value < 0.2:
		return 2
	else:
		return 3

# Returns height in position based on noise
func get_height(pos):
	var height = noise.get_noise_2dv(pos)
	height *= 7
	height *= abs(height)
	height = stepify(height,0.025)
	return height


# Randomises noise
func randomize_noise():
	if noise:
		randomize()
		noise.seed = randi()

# Random noise each time
func _ready():
	randomize_noise()

#########
## END ##
#########

# Additional enhancements


