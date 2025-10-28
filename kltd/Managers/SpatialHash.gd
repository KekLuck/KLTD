# SpatialHash.gd
# Schnelles räumliches Lookup-System für Gegner
# O(1) statt O(n) für "finde alle Gegner in Radius"
class_name SpatialHash
extends RefCounted

# Grid cell size - sollte ca. 2-4x die größte Turm-Range sein
var cell_size: float = 4.0

# Hash map: cell_key -> Array[EnemyData]
var grid: Dictionary = {}

# Konvertiert Weltposition zu Grid-Koordinaten
func world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(
		int(floor(pos.x / cell_size)),
		int(floor(pos.z / cell_size))
	)

# Generiert einen eindeutigen Key für eine Cell
func cell_to_key(cell: Vector2i) -> int:
	# Cantor pairing function für eindeutigen hash
	return int((cell.x + cell.y) * (cell.x + cell.y + 1) / 2 + cell.y)

# Fügt einen Gegner ins Grid ein
func insert(enemy: EnemyData):
	var cell = world_to_cell(enemy.position)
	var key = cell_to_key(cell)
	
	if not grid.has(key):
		grid[key] = []
	
	grid[key].append(enemy)

# Entfernt einen Gegner aus dem Grid
func remove(enemy: EnemyData):
	var cell = world_to_cell(enemy.position)
	var key = cell_to_key(cell)
	
	if grid.has(key):
		grid[key].erase(enemy)
		# Cleanup leere cells
		if grid[key].is_empty():
			grid.erase(key)

# Update Position eines Gegners (entfernt + fügt neu ein)
func update_position(enemy: EnemyData, old_pos: Vector3):
	var old_cell = world_to_cell(old_pos)
	var new_cell = world_to_cell(enemy.position)
	
	# Nur wenn Cell gewechselt wurde
	if old_cell != new_cell:
		remove_from_cell(enemy, old_cell)
		insert(enemy)

# Hilfsfunktion: Entfernt aus spezifischer Cell
func remove_from_cell(enemy: EnemyData, cell: Vector2i):
	var key = cell_to_key(cell)
	if grid.has(key):
		grid[key].erase(enemy)
		if grid[key].is_empty():
			grid.erase(key)

# Findet alle Gegner in einem Radius
func query_radius(center: Vector3, radius: float) -> Array[EnemyData]:
	var result: Array[EnemyData] = []
	
	# Berechne welche Cells wir checken müssen
	var center_cell = world_to_cell(center)
	var cell_radius = int(ceil(radius / cell_size))
	
	# Check alle relevanten Cells
	for x in range(center_cell.x - cell_radius, center_cell.x + cell_radius + 1):
		for y in range(center_cell.y - cell_radius, center_cell.y + cell_radius + 1):
			var cell = Vector2i(x, y)
			var key = cell_to_key(cell)
			
			if not grid.has(key):
				continue
			
			# Check jeden Gegner in dieser Cell
			for enemy in grid[key]:
				var distance = center.distance_to(enemy.position)
				if distance <= radius:
					result.append(enemy)
	
	return result

# Findet den nächsten Gegner in Radius
func query_nearest(center: Vector3, radius: float) -> EnemyData:
	var nearest: EnemyData = null
	var nearest_dist = radius
	
	var center_cell = world_to_cell(center)
	var cell_radius = int(ceil(radius / cell_size))
	
	for x in range(center_cell.x - cell_radius, center_cell.x + cell_radius + 1):
		for y in range(center_cell.y - cell_radius, center_cell.y + cell_radius + 1):
			var cell = Vector2i(x, y)
			var key = cell_to_key(cell)
			
			if not grid.has(key):
				continue
			
			for enemy in grid[key]:
				var distance = center.distance_to(enemy.position)
				if distance < nearest_dist:
					nearest_dist = distance
					nearest = enemy
	
	return nearest

# Clearet das komplette Grid
func clear():
	grid.clear()

# Debug: Gibt Statistiken aus
func get_stats() -> Dictionary:
	var total_enemies = 0
	var occupied_cells = grid.size()
	
	for cell_enemies in grid.values():
		total_enemies += cell_enemies.size()
	
	return {
		"total_enemies": total_enemies,
		"occupied_cells": occupied_cells,
		"cell_size": cell_size,
		"avg_enemies_per_cell": float(total_enemies) / max(1, occupied_cells)
	}
