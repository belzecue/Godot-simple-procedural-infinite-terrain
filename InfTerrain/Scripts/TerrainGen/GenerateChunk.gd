class_name GenerateChunk extends Spatial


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


# Generate chunk
static func exec(params: GenerateChunkParams) -> Array:
	
	var vertices = PoolVector3Array()
	var uvs = PoolVector2Array()
	
	var cornerValues = PoolIntArray()
	var cornerHeights = PoolRealArray()
	
	# Calculate 2d origin
	var origin2d = params.chunkIndex * params.gridSize
	
	# Calculate cell size
	var cellSize = Vector3.ONE
	var textureSize = Vector2.ONE/params.tilesheetSize
	var tileSize = Vector2.ONE - params.tileMargin
	
	# Create new meshInstance
	var meshInstance = MeshInstance.new()
	meshInstance.translation.x = origin2d.x
	meshInstance.translation.z = origin2d.y

	# Generate surfaces
	# Create new SurfaceTool
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.add_smooth_group(true)

	# Set material
	st.set_material(params.material)
		
	# Loop through grid
	for y in int(params.gridSize.y):
		for x in int(params.gridSize.x):
			var cellPos = Vector3(x,0,y)
			var cellPos2d = Vector2(x,y)
		
			# Define trig values
			var trigValues = PoolIntArray()
			# Generating values using marching squares
			if params.marchingSquares and params.generatorHasValueFunc:
				var cellCornerValues = PoolIntArray()
				if cellPos2d.x == 0 or cellPos2d.y == 0:
					for v in cornerVectors:
						cellCornerValues.append(params.generator.get_value(v+cellPos2d+origin2d))
				else:
						cellCornerValues.append(cornerValues[(y-1)*params.gridSize.x*4+x*4+2])
						cellCornerValues.append(cornerValues[(y-1)*params.gridSize.x*4+x*4+3])
						cellCornerValues.append(cornerValues[y*params.gridSize.x*4+(x-1)*4+3])
						cellCornerValues.append(params.generator.get_value(cornerVectors[3]+cellPos2d+origin2d))
				cornerValues.append_array(cellCornerValues)
				trigValues = GetTrigsMarching.exec(cellCornerValues)
			# Generating values without using marching squares
			else:
				var value = 0
				if params.generatorHasValueFunc:
					value = params.generator.get_value(cellPos2d+origin2d)
				trigValues = [value]
		
			# Generating heights
			if params.generatorHasHeightFunc:
				var cellCornerHeights = PoolRealArray()
				if cellPos2d.x == 0 or cellPos2d.y == 0:
					for v in cornerVectors:
						cellCornerHeights.append(params.generator.get_height(v+cellPos2d+origin2d))
				else:
						cellCornerHeights.append(cornerHeights[(y-1)*params.gridSize.x*4+x*4+2])
						cellCornerHeights.append(cornerHeights[(y-1)*params.gridSize.x*4+x*4+3])
						cellCornerHeights.append(cornerHeights[y*params.gridSize.x*4+(x-1)*4+3])
						cellCornerHeights.append(params.generator.get_height(cornerVectors[3]+cellPos2d+origin2d))
				cornerHeights.append_array(cellCornerHeights)
						
			# Add triangles
			for trig in range(8):
				# Find value
				var trigValue = trigValues[0]
				if params.marchingSquares:
					var trigIndex = trig
					trigValue = trigValues[trigIndex]

				# Add vertices
				for i in range(3):
					var vert = Vector3(cell[trig*6+i*2], 0, cell[trig*6+i*2+1])
					# Add height
					if params.generatorHasHeightFunc:
						var cellIndex = y*params.gridSize.x*4+x*4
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
					uvPos.y = floor(trigValue/params.tilesheetSize.x)
					uvPos.x = trigValue - uvPos.y*params.tilesheetSize.x
					uvPos += params.tileMargin/2
					# Add vertex
					uvs.append(Vector2(vert.x,vert.z)*tileSize*textureSize+uvPos*textureSize)
					st.add_uv(Vector2(vert.x,vert.z)*tileSize*textureSize+uvPos*textureSize)
					#st.add_uv(Vector2.ZERO)
					var vertex = (vert+cellPos+params.offset)*cellSize
					st.add_vertex(vertex)
					vertices.append(vertex)
				
	# Generate normals and tangents
	st.generate_normals()
	st.generate_tangents()
	# Commit
	meshInstance.mesh = st.commit()
	meshInstance.name = str(params.chunkIndex)
	
	return [meshInstance, vertices]



