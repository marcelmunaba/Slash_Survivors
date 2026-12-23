class_name EnemyRoutes
extends Node
#Finds ways around the trees, houses, lamps, flags and invisible walls.
#Every kind of enemy has its own grid, because a boss needs wider gaps than a soldier.
#Each grid is made once, when the first enemy of its kind needs it. If an obstacle changes, call update()

const OBJECTS = 32 #physics layer "objects"
const CELL = 16 #pixels
const AREA = Rect2i(-6, -12, 92, 72) #the whole level, in cells
const NEARBY = 6 #cells
const TRIES = 6 #most ends to try for one route

var grids: Dictionary = {} #collision shape: AStarGrid2D
var poses: Dictionary = {} #collision shape: its transform for an enemy at (0, 0)
var nearby: Array[Vector2i] = [] #steps to the cells around a cell, closest first

func _ready() -> void:
	for y in range(-NEARBY, NEARBY + 1):
		for x in range(-NEARBY, NEARBY + 1):
			nearby.append(Vector2i(x, y))
	nearby.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.length_squared() < b.length_squared())

#The corners on the way to the target. Empty if the enemy can walk straight at it
func find(enemy: Enemy, target: Vector2) -> PackedVector2Array:
	if is_clear(enemy, target):
		return []
	var grid: AStarGrid2D = grid_for(enemy)
	var path: PackedVector2Array = path_near(grid, cell_at(enemy.position), cell_at(target))
	if path.size() < 2:
		return []
	#he is already closer than the route could bring him
	if enemy.position.distance_to(target) <= path[-1].distance_to(target):
		return []
	return shorten(enemy, path)

#Both can stand in a cell where the enemy doesn't fit exactly: then the closest cells where he does count
func path_near(grid: AStarGrid2D, from: Vector2i, to: Vector2i) -> PackedVector2Array:
	var starts: Array[Vector2i] = free_cells(grid, from, 1)
	if starts.is_empty():
		return []
	for end in free_cells(grid, to, TRIES): #the closest one can be behind a wall
		var path: PackedVector2Array = grid.get_point_path(starts[0], end)
		if not path.is_empty():
			return path
	return []

func free_cells(grid: AStarGrid2D, around: Vector2i, count: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for step in nearby:
		var cell: Vector2i = around + step
		if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):
			cells.append(cell)
			if cells.size() == count:
				break
	return cells

#leaves out the start of the path as far as the enemy can walk straight
func shorten(enemy: Enemy, path: PackedVector2Array) -> PackedVector2Array:
	var first: int = path.size() - 1
	while first > 1 and not is_clear(enemy, path[first]):
		first = maxi(1, first * 3 / 4)
	return path.slice(first)

func is_clear(enemy: Enemy, target: Vector2) -> bool:
	var query: PhysicsShapeQueryParameters2D = shape_query(enemy, enemy.position)
	var space: PhysicsDirectSpaceState2D = enemy.get_world_2d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty(): #cast_motion ignores what he already touches
		return false
	query.motion = target - enemy.position
	return space.cast_motion(query)[0] == 1.0

#the enemy's own collision shape, as if he stood at the place
func shape_query(enemy: Enemy, place: Vector2) -> PhysicsShapeQueryParameters2D:
	var pose: Transform2D = enemy.transform * enemy.collision.transform
	pose.origin -= enemy.position
	return pose_query(enemy.collision.shape, pose, place)

func pose_query(shape: Shape2D, pose: Transform2D, place: Vector2) -> PhysicsShapeQueryParameters2D:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = pose
	query.transform.origin += place
	query.collision_mask = OBJECTS
	return query

func cell_at(place: Vector2) -> Vector2i:
	return Vector2i((place / CELL).floor()).clamp(AREA.position, AREA.end - Vector2i.ONE)

func grid_for(enemy: Enemy) -> AStarGrid2D:
	var shape: Shape2D = enemy.collision.shape
	if not grids.has(shape):
		poses[shape] = shape_query(enemy, Vector2.ZERO).transform
		grids[shape] = make_grid()
		check_cells(shape, AREA)
	return grids[shape]

#an obstacle in this part of the level (in pixels) is gone or new
func update(area: Rect2) -> void:
	var start: Vector2i = cell_at(area.position)
	for shape: Shape2D in grids:
		check_cells(shape, Rect2i(start, cell_at(area.end) - start + Vector2i.ONE))

func make_grid() -> AStarGrid2D:
	var grid: AStarGrid2D = AStarGrid2D.new()
	grid.region = AREA
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) / 2 #walk through the middle of the cells
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	return grid

func check_cells(shape: Shape2D, cells: Rect2i) -> void:
	var grid: AStarGrid2D = grids[shape]
	var space: PhysicsDirectSpaceState2D = get_viewport().world_2d.direct_space_state
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			var cell: Vector2i = Vector2i(x, y)
			var query: PhysicsShapeQueryParameters2D = pose_query(shape, poses[shape], grid.get_point_position(cell))
			grid.set_point_solid(cell, not space.intersect_shape(query, 1).is_empty())
