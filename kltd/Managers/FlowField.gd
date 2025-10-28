# FlowField.gd
# Berechnet ein Vektorfeld für effiziente Pathfinding von tausenden Gegnern
class_name FlowField
extends Node

const MAP_WIDTH = 30
const MAP_HEIGHT = 18
const CELL_SIZE = 1.0

# Flow field data: für jede Zelle die Bewegungsrichtung
var flow_field: Array[Vector3] = []
# Cost field: Dijkstra distances vom Ziel
var cost_field: Array[float] = []
# Blockierte Zellen (Türme)
var blocked_cells: Array[bool] = []

# Zielposition (z.B. Ende des Pfades)
var goal_position: Vector3 = Vector3.ZERO

func _init():
	_initialize_fields()

func _initialize_fields():
	var total_cells = MAP_WIDTH * MAP_HEIGHT
	flow_field.resize(total_cells)
	cost_field.resize(total_cells)
	blocked_cells.resize(total_cells)
	
	for i in range(total_cells):
		flow_field[i] = Vector3.ZERO
		cost_field[i] = INF
		blocked_cells[i] = false

# Konvertiert Weltposition zu Grid-Koordinaten
func world_to_grid(world_pos: Vector3) -> Vector2i:
	var x = int(floor(world_pos.x + MAP_WIDTH / 2.0))
	var z = int(floor(world_pos.z + MAP_HEIGHT / 2.0))
	return Vector2i(x, z)

# Konvertiert Grid-Koordinaten zu Array-Index
func grid_to_index(grid_pos: Vector2i) -> int:
	return grid_pos.y * MAP_WIDTH + grid_pos.x

# Prüft ob Grid-Position valide ist
func is_valid_grid_pos(grid_pos: Vector2i) -> bool:
	return grid_pos.x >= 0 and grid_pos.x < MAP_WIDTH and grid_pos.y >= 0 and grid_pos.y < MAP_HEIGHT

# Konvertiert Grid zu Weltposition (Zellenmitte)
func grid_to_world(grid_pos: Vector2i) -> Vector3:
	var x = grid_pos.x - MAP_WIDTH / 2.0 + 0.5
	var z = grid_pos.y - MAP_HEIGHT / 2.0 + 0.5
	return Vector3(x, 0, z)

# Setzt eine Zelle als blockiert/frei
func set_cell_blocked(world_pos: Vector3, blocked: bool):
	var grid_pos = world_to_grid(world_pos)
	if is_valid_grid_pos(grid_pos):
		var idx = grid_to_index(grid_pos)
		blocked_cells[idx] = blocked
		# Flowfield muss neu berechnet werden
		calculate_flow_field()

# Setzt das Ziel und berechnet Flowfield
func set_goal(world_pos: Vector3):
	goal_position = world_pos
	calculate_flow_field()

# Hauptberechnung: Dijkstra + Flow Field
func calculate_flow_field():
	# Reset cost field
	for i in range(cost_field.size()):
		cost_field[i] = INF
	
	# Dijkstra vom Ziel aus
	var goal_grid = world_to_grid(goal_position)
	if not is_valid_grid_pos(goal_grid):
		push_error("Goal position outside map bounds!")
		return
	
	var goal_idx = grid_to_index(goal_grid)
	cost_field[goal_idx] = 0.0
	
	# Priority Queue (simpler Array, könnte optimiert werden)
	var open_list: Array[Vector2i] = [goal_grid]
	var visited: Array[bool] = []
	visited.resize(MAP_WIDTH * MAP_HEIGHT)
	visited.fill(false)
	
	# 8-directional neighbors (oder 4 für nur orthogonal)
	var neighbors = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)
	]
	
	while not open_list.is_empty():
		# Finde cell mit niedrigstem cost
		var current = open_list[0]
		var current_idx = grid_to_index(current)
		var min_cost = cost_field[current_idx]
		var min_index = 0
		
		for i in range(1, open_list.size()):
			var cell = open_list[i]
			var idx = grid_to_index(cell)
			if cost_field[idx] < min_cost:
				min_cost = cost_field[idx]
				current = cell
				current_idx = idx
				min_index = i
		
		open_list.remove_at(min_index)
		
		if visited[current_idx]:
			continue
		visited[current_idx] = true
		
		# Check alle Nachbarn
		for neighbor_offset in neighbors:
			var neighbor = current + neighbor_offset
			
			if not is_valid_grid_pos(neighbor):
				continue
			
			var neighbor_idx = grid_to_index(neighbor)
			
			if blocked_cells[neighbor_idx] or visited[neighbor_idx]:
				continue
			
			# Kosten: diagonal = sqrt(2), orthogonal = 1
			var move_cost = 1.0 if abs(neighbor_offset.x) + abs(neighbor_offset.y) == 1 else 1.414
			var new_cost = cost_field[current_idx] + move_cost
			
			if new_cost < cost_field[neighbor_idx]:
				cost_field[neighbor_idx] = new_cost
				if neighbor not in open_list:
					open_list.append(neighbor)
	
	# Generiere Flow Field aus Cost Field
	_generate_flow_from_cost()

# Berechnet Bewegungsvektoren aus dem Cost Field
func _generate_flow_from_cost():
	var neighbors = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)
	]
	
	for y in range(MAP_HEIGHT):
		for x in range(MAP_WIDTH):
			var current = Vector2i(x, y)
			var current_idx = grid_to_index(current)
			
			if blocked_cells[current_idx] or cost_field[current_idx] == INF:
				flow_field[current_idx] = Vector3.ZERO
				continue
			
			# Finde Nachbar mit niedrigstem Cost
			var best_direction = Vector3.ZERO
			var lowest_cost = cost_field[current_idx]
			
			for neighbor_offset in neighbors:
				var neighbor = current + neighbor_offset
				
				if not is_valid_grid_pos(neighbor):
					continue
				
				var neighbor_idx = grid_to_index(neighbor)
				
				if cost_field[neighbor_idx] < lowest_cost:
					lowest_cost = cost_field[neighbor_idx]
					best_direction = Vector3(neighbor_offset.x, 0, neighbor_offset.y)
			
			flow_field[current_idx] = best_direction.normalized()

# Holt die Bewegungsrichtung für eine Weltposition
func get_flow_direction(world_pos: Vector3) -> Vector3:
	var grid_pos = world_to_grid(world_pos)
	if not is_valid_grid_pos(grid_pos):
		return Vector3.ZERO
	
	var idx = grid_to_index(grid_pos)
	return flow_field[idx]

# Debug: Visualisiere das Flow Field
func debug_draw_flow_field(immediate_mesh: ImmediateMesh):
	immediate_mesh.clear_surfaces()
	immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	
	for y in range(MAP_HEIGHT):
		for x in range(MAP_WIDTH):
			var grid_pos = Vector2i(x, y)
			var idx = grid_to_index(grid_pos)
			
			if blocked_cells[idx] or flow_field[idx] == Vector3.ZERO:
				continue
			
			var world_pos = grid_to_world(grid_pos)
			var direction = flow_field[idx] * 0.4
			
			immediate_mesh.surface_add_vertex(world_pos)
			immediate_mesh.surface_add_vertex(world_pos + direction)
	
	immediate_mesh.surface_end()
