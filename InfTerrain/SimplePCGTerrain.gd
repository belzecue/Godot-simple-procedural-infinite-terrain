# Based on MIT-licensed code: Copyright (c) 2021 Alex Karev (SandEbru)
# https://github.com/alex-karev/godot-simple-procedural-terrain
# https://github.com/belzecue/godot-simple-procedural-terrain/blob/main/LICENSE

# Procedural 3d terrain with tilemaps
extends Spatial
class_name SimplePCGTerrain

# Signals
signal chunk_spawned(chunkIndex)
signal chunk_removed(chunkIndex)

# Generator
export(NodePath) var generatorNode
export(NodePath) var playerNode
# Chunk System
export var chunkLoadRadius: int = 0
#export var chunkSize: Vector2 = Vector2(50,50)
export var mapUpdateTime: float = 0.1
# Grid size (for 1 chunk)
export var gridSize: Vector2 = Vector2(51,51)
# Enabling/Disabling marching squares
export var marchingSquares: bool = true
# Physics
export var addCollision: bool = true
# Material
export(Array, Material) var materials
enum {ALL, WHITELIST, BLACKLIST}
export(Array, int, "all", "whitelist", "blacklist") var materialFilters
export(Array, String) var materialValues
# Tilesheet
export var tilesheetSize: Vector2 = Vector2(2,2)
export var tileMargin: Vector2 = Vector2(0.01,0.01)
# Additional
export var offset: Vector3 = Vector3(-0.5,0,-0.5)

# Generator
var generator
var generatorHasValueFunc:bool = false
var generatorHasHeightFunc:bool = false
var player

# Chunk loading
var loadedChunks = {} # vector2 (pos) = meshInstance

# Second thread
var thread
var threadTime = 0.0
var threadActive = true
#onready var mutex: Mutex = Mutex.new()
onready var threadTimeMutex: Mutex = Mutex.new()

# Quad corners
const cornerVectors = PoolVector2Array([
	Vector2.ZERO, Vector2(1,0),
	Vector2(0,1), Vector2(1,1)
	])
	
# Trigs for each cell
# |0  1|
# |2  3|
const cell = PoolRealArray([
	# Quad 0
	# 0
	0,   0,
	0.5, 0,
	0,   0.5,
	# 1
	0,   0.5,
	0.5, 0,
	0.5, 0.5,
	# Quad 1
	# 2
	0.5, 0.5,
	0.5, 0,
	1,   0.5,
	# 3
	1,   0.5,
	0.5, 0,
	1,   0,
	# Quad 2
	# 4
	0,   1,
	0,   0.5,
	0.5, 1,
	# 5
	0.5, 1,
	0,   0.5,
	0.5, 0.5,
	# Quad 3
	# 6
	0.5, 0.5,
	1,   0.5,
	0.5, 1,
	# 7
	0.5, 1,
	1,   0.5,
	1,   1
	])



# Connect to generator and start mesh generation
func _ready():
	# Signals
	connect("chunk_spawned", self, "chunk_spawned")
	connect("chunk_removed", self, "chunk_removed")
	
	# Find generator
	if generatorNode:
		generator = get_node(generatorNode)
		# Check if generator has value and height functions
		if generator.has_method("get_value"):
			generatorHasValueFunc = true
		if generator.has_method("get_height"):
			generatorHasHeightFunc = true
	# Find player
	if playerNode:
		player = get_node(playerNode)
	# Create thread
	thread = Thread.new()
	thread.start(self, "map_update", 0)

#
# Utility Functions
#

# Get value for each trig in cell using marhing squares
func get_trigs_marching(corners: PoolIntArray):
	# Case 1
	# |1 1|
	# |1 1|
	if corners[0] == corners[1]\
	and corners[0] == corners[2]\
	and corners[0] == corners[3]:
		return PoolIntArray([
			corners[0],corners[0],corners[0],corners[0],
			corners[0],corners[0],corners[0],corners[0]
		])
	# Case 2
	# |1 2|
	# |1 1|
	elif corners[0] == corners[2]\
	and corners[0] == corners[3]\
	and corners[0] != corners[1]:
		return PoolIntArray([
			corners[0],corners[0],corners[0],corners[1],
			corners[0],corners[0],corners[0],corners[0]
		])
	# Case 3
	# |2 1|
	# |1 1|
	elif corners[1] == corners[2]\
	and corners[1] == corners[3]\
	and corners[1] != corners[0]:
		return PoolIntArray([
			corners[0],corners[1],corners[1],corners[1],
			corners[1],corners[1],corners[1],corners[1]
		])
	# Case 4
	# |2 2|
	# |1 1|
	elif corners[0] == corners[1]\
	and corners[0] != corners[2]\
	and corners[2] == corners[3]:
		return PoolIntArray([
			corners[0],corners[0],corners[0],corners[0],
			corners[2],corners[2],corners[2],corners[2]
		])
	# Case 5
	# |2 3|
	# |1 1|
	elif corners[0] != corners[1]\
	and corners[0] != corners[2]\
	and corners[2] == corners[3]:
		return PoolIntArray([
			corners[0],corners[2],corners[2],corners[1],
			corners[2],corners[2],corners[2],corners[2]
		])
	# Case 6
	# |1 1|
	# |1 2|
	elif corners[0] == corners[1]\
	and corners[0] == corners[2]\
	and corners[0] != corners[3]:
		return PoolIntArray([
			corners[0],corners[0],corners[0],corners[0],
			corners[0],corners[0],corners[0],corners[3]
		])
	# Case 7
	# |1 2|
	# |1 2|
	elif corners[0] == corners[2]\
	and corners[0] != corners[1]\
	and corners[1] == corners[3]:
		return PoolIntArray([
			corners[0],corners[0],corners[1],corners[1],
			corners[0],corners[0],corners[1],corners[1]
		])
	# Case 8
	# |1 2|
	# |1 3|
	elif corners[0] == corners[2]\
	and corners[0] != corners[1]\
	and corners[0] != corners[3]\
	and corners[1] != corners[3]:
		return PoolIntArray([
			corners[0],corners[0],corners[0],corners[1],
			corners[0],corners[0],corners[0],corners[3]
		])
	# Case 9
	# |1 2|
	# |2 1|
	elif corners[0] == corners[3]\
	and corners[0] != corners[1]\
	and corners[0] != corners[2]\
	and corners[1] == corners[2]:
		return PoolIntArray([
			corners[0],corners[0],corners[0],corners[1],
			corners[1],corners[0],corners[0],corners[0]
		])
	# Case 10
	# |1 1|
	# |2 1|
	elif corners[0] == corners[1]\
	and corners[0] == corners[3]\
	and corners[0] != corners[2]:
		return PoolIntArray([
			corners[0],corners[0],corners[0],corners[0],
			corners[2],corners[0],corners[0],corners[0]
		])
	# Case 11
	# |1 2|
	# |3 1|
	elif corners[0] == corners[3]\
	and corners[0] != corners[1]\
	and corners[0] != corners[2]\
	and corners[1] != corners[2]:
		return PoolIntArray([
			corners[0],corners[0],corners[0],corners[1],
			corners[2],corners[0],corners[0],corners[0]
		])
	# Case 12
	# |2 1|
	# |1 3|
	elif corners[1] == corners[2]\
	and corners[0] != corners[3]:
		return PoolIntArray([
			corners[0],corners[1],corners[1],corners[1],
			corners[1],corners[1],corners[1],corners[3]
		])
	# Case 13
	# |2 1|
	# |3 1|
	elif corners[0] != corners[1]\
	and corners[0] != corners[2]\
	and corners[1] == corners[3]:
		return PoolIntArray([
			corners[0],corners[1],corners[1],corners[1],
			corners[2],corners[1],corners[1],corners[1]
		])
	# Case 14
	# |1 1|
	# |2 3|
	elif corners[0] == corners[1]\
	and corners[0] != corners[2]\
	and corners[0] != corners[3]\
	and corners[2] != corners[3]:
		return PoolIntArray([
			corners[0],corners[0],corners[0],corners[0],
			corners[2],corners[0],corners[0],corners[3]
		])
	# Case 15
	# |1 2|
	# |3 4|
	else:
		return PoolIntArray([
			corners[0],corners[0],corners[1],corners[1],
			corners[2],corners[2],corners[3],corners[3]
		])
		
#
# Terrain Generation
#

# Generate new surface

# Generate chunk
func generate_chunk(chunkIndex: Vector2):
	var faces = PoolVector3Array()
	var cornerValues = PoolIntArray()
	var cornerHeights = PoolRealArray()
	
	# Calculate 2d origin
	var origin2d = chunkIndex * gridSize
	
	# Calculate cell size
	var cellSize = Vector3.ONE
	var textureSize = Vector2.ONE/tilesheetSize
	var tileSize = Vector2.ONE - tileMargin
	
	# Create new meshInstance
	var meshInstance = MeshInstance.new()
	meshInstance.translation.x = origin2d.x
	meshInstance.translation.z = origin2d.y
	call_deferred("add_child", meshInstance)

	# Generate surfaces
	for surfaceIndex in range(materials.size()):
		# Create new SurfaceTool
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Set material
		st.set_material(materials[surfaceIndex])
		# Set material filter
		var filterMode = ALL
		if surfaceIndex < materialFilters.size():
			filterMode = materialFilters[surfaceIndex]
		var filterValues = []
		if surfaceIndex < materialValues.size():
			for val in materialValues[surfaceIndex].replace(" ","").split(","):
				filterValues.append(int(val))
			
		# Loop through grid
		for y in int(gridSize.y):
			for x in int(gridSize.x):
				var cellPos = Vector3(x,0,y)
				var cellPos2d = Vector2(x,y)
			
				# Define trig values
				var trigValues = PoolIntArray()
				# Generating values using marching squares
				if marchingSquares and generatorHasValueFunc:
					var cellCornerValues = PoolIntArray()
					if cellPos2d.x == 0 or cellPos2d.y == 0:
						for v in cornerVectors:
							cellCornerValues.append(generator.get_value(v+cellPos2d+origin2d))
					else:
							cellCornerValues.append(cornerValues[(y-1)*gridSize.x*4+x*4+2])
							cellCornerValues.append(cornerValues[(y-1)*gridSize.x*4+x*4+3])
							cellCornerValues.append(cornerValues[y*gridSize.x*4+(x-1)*4+3])
							cellCornerValues.append(generator.get_value(cornerVectors[3]+cellPos2d+origin2d))
					cornerValues.append_array(cellCornerValues)
					trigValues = get_trigs_marching(cellCornerValues)
				# Generating values without using marching squares
				else:
					var value = 0
					if generatorHasValueFunc:
						value = generator.get_value(cellPos2d+origin2d)
					trigValues = [value]
			
				# Generating heights
				if generatorHasHeightFunc:
					var cellCornerHeights = PoolRealArray()
					if cellPos2d.x == 0 or cellPos2d.y == 0:
						for v in cornerVectors:
							cellCornerHeights.append(generator.get_height(v+cellPos2d+origin2d))
					else:
							cellCornerHeights.append(cornerHeights[(y-1)*gridSize.x*4+x*4+2])
							cellCornerHeights.append(cornerHeights[(y-1)*gridSize.x*4+x*4+3])
							cellCornerHeights.append(cornerHeights[y*gridSize.x*4+(x-1)*4+3])
							cellCornerHeights.append(generator.get_height(cornerVectors[3]+cellPos2d+origin2d))
					cornerHeights.append_array(cellCornerHeights)
							
				# Add triangles
				for trig in range(8):
					# Find value
					var trigValue = trigValues[0]
					if marchingSquares:
						var trigIndex = trig
						trigValue = trigValues[trigIndex]

					# Filter by values
					if filterMode == WHITELIST:
						if not trigValue in filterValues:
							continue
					elif filterMode == BLACKLIST:
						if trigValue in filterValues:
							continue
					
					# Add vertices
					for i in range(3):
						var vert = Vector3(cell[trig*6+i*2], 0, cell[trig*6+i*2+1])
						# Add height
						if generatorHasHeightFunc:
							var cellIndex = y*gridSize.x*4+x*4
							if vert.x == 0.5 and vert.z == 0.5:
								vert.y = lerp(cornerHeights[cellIndex],cornerHeights[cellIndex+3],0.5)
								vert.y = lerp(vert.y,lerp(cornerHeights[cellIndex+1],cornerHeights[cellIndex+2],0.5),0.5)
							elif vert.x == 0.5:
								vert.y = lerp(cornerHeights[cellIndex+vert.z*2], cornerHeights[cellIndex+vert.z*2+1], 0.5)
							elif vert.z == 0.5:
								vert.y = lerp(cornerHeights[cellIndex+vert.x], cornerHeights[cellIndex+2+vert.x], 0.5)
							else:
								vert.y = cornerHeights[cellIndex+vert.z*2+vert.x]
						# Calculate UV
						var uvPos = Vector2.ZERO
						uvPos.y = floor(trigValue/tilesheetSize.x)
						uvPos.x = trigValue - uvPos.y*tilesheetSize.x
						uvPos += tileMargin/2
						# Add vertex
						st.add_uv(Vector2(vert.x,vert.z)*tileSize*textureSize+uvPos*textureSize)
						var vertex = (vert+cellPos+offset)*cellSize
						st.add_smooth_group(true)
						st.add_vertex(vertex)
						faces.append(vertex)
					
		# Generate normals and tangents
		st.generate_normals()
		st.generate_tangents()
		# Commit
		if surfaceIndex == 0:
			meshInstance.mesh = st.commit()
		else:
			st.commit(meshInstance.mesh)
		
	# Add collision
	if addCollision:
		call_deferred("add_collision_node", faces, meshInstance)
	
	# Add to loaded
	loadedChunks[chunkIndex] = meshInstance

	# Emit signal
	emit_signal("chunk_spawned",chunkIndex)


func add_collision_node(faces: PoolVector3Array, meshInstance: MeshInstance) -> void:
	var concaveShape = ConcavePolygonShape.new()
	concaveShape.set_faces(faces)
	var collisionShape = CollisionShape.new()
	collisionShape.shape = concaveShape
	var staticBody = StaticBody.new()
	staticBody.add_child(collisionShape)
	meshInstance.add_child(staticBody)


# Remove chunk
func remove_chunk(chunkIndex: Vector2):
	# Free nodes
	var chunk = loadedChunks[chunkIndex]
	chunk.call_deferred("queue_free")
	# Emit signal
	emit_signal("chunk_removed", chunkIndex)
	# Remove from array
	loadedChunks.erase(chunkIndex)
	

#
# Chunk System
#

# Update map at mapUpdateTime rate
func map_update(_i):
	while threadActive:
		#mutex.lock()
		threadTimeMutex.lock()
		if threadTime < mapUpdateTime:
			threadTimeMutex.unlock()
			#mutex.unlock()
			continue
		threadTime = 0.0
		threadTimeMutex.unlock()
		# Get player position
		var playerPosition = translation
		if player:
			playerPosition = player.translation
		# Define current chunk
		var currentChunk = Vector2.ZERO
		currentChunk.x = floor(playerPosition.x/gridSize.x)
		currentChunk.y = floor(playerPosition.z/gridSize.y)
		# Define needed chunks
		var neededChunks = {}
		neededChunks[currentChunk] = null
		if chunkLoadRadius != 0:
			for ring in range(1, chunkLoadRadius+1):
				for x in range(ring*2+1):
					neededChunks[Vector2(x-ring,-ring)+currentChunk] = null
					neededChunks[Vector2(x-ring,ring)+currentChunk] = null
				for y in range(1,ring*2):
					neededChunks[Vector2(ring,y-ring)+currentChunk] = null
					neededChunks[Vector2(-ring,y-ring)+currentChunk] = null
		# Generate needed chunks
		for chunkIndex in neededChunks:
			if not chunkIndex in loadedChunks:
				generate_chunk(chunkIndex)
				break
		# Remove unneeded chunks
		for chunkIndex in loadedChunks:
			if not chunkIndex in neededChunks:
				remove_chunk(chunkIndex)
				break
		#mutex.unlock()

# Debug messages (from SimplePCGTerrain signals)
export var maxDebugLines: int = 20
var debugLines = 0
onready var label: Node = get_node("../ChunkDebug")

func chunk_spawned(chunkIndex):
	label.text += "\nChunk spawned: " +str(chunkIndex)
	debugLines += 1
	skip_lines()

func chunk_removed(chunkIndex):
	label.text += ". Chunk removed: " +str(chunkIndex)


func skip_lines():
	if debugLines > maxDebugLines:
		label.lines_skipped += debugLines - maxDebugLines
		debugLines = maxDebugLines


# Increase threadTime
func _process(delta):
	threadTimeMutex.lock()
	threadTime += delta
	threadTimeMutex.unlock()

# Close thread on exit
func _exit_tree():
	threadActive = false
	thread.wait_to_finish()


"""
# These need to be mutexed
threadActive
threadTime

# The rest are only read from the second thread and untouched
# by the main thread after initialisaton, so don't require any mutex.
mapUpdateTime
player
gridSize
chunkLoadRadius
loadedChunks
tilesheetSize
tileMargin
materials
materialFilters
materialValues
marchingSquares
generatorHasValueFunc
generatorHasHeightFunc
cornerVectors
cell
offset
addCollision
"""
