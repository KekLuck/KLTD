# ============================================================================
# TowerManager.gd
# Verwaltet alle Türme
# ============================================================================
class_name TowerManager
extends Node

var towers: Array[TowerData] = []
var next_tower_id: int = 0

var enemy_manager: EnemyManager
var flow_field: FlowField

# Visual representation
var tower_meshes: Dictionary = {}  # tower_id -> MeshInstance3D

func _init(p_enemy_manager: EnemyManager, p_flow_field: FlowField):
	enemy_manager = p_enemy_manager
	flow_field = p_flow_field

# Platziere einen neuen Turm
func place_tower(world_pos: Vector3, tower_type: String = "basic") -> TowerData:
	var tower = TowerData.new(next_tower_id, world_pos, tower_type)
	next_tower_id += 1
	towers.append(tower)
	
	# WICHTIG: Blockiere diese Zelle im FlowField
	# Muss GENAU die Grid-Position treffen
	var grid_pos = flow_field.world_to_grid(world_pos)
	var grid_world = flow_field.grid_to_world(grid_pos)
	print("Placing tower at world: ", world_pos, " -> grid: ", grid_pos, " -> snapped: ", grid_world)
	
	flow_field.set_cell_blocked(grid_world, true)
	
	# Erstelle Visual (an snapped position!)
	tower.position = grid_world
	_create_tower_visual(tower)
	
	return tower

# Entferne Turm
func remove_tower(tower: TowerData):
	var idx = towers.find(tower)
	if idx != -1:
		# Unblockiere FlowField
		flow_field.set_cell_blocked(tower.position, false)
		
		# Entferne Visual
		if tower_meshes.has(tower.id):
			tower_meshes[tower.id].queue_free()
			tower_meshes.erase(tower.id)
		
		towers.remove_at(idx)

# Erstelle visuelle Repräsentation
func _create_tower_visual(tower: TowerData):
	var mesh_instance = MeshInstance3D.new()
	
	# Einfacher Cylinder für jetzt
	var cylinder = CylinderMesh.new()
	cylinder.top_radius = 0.3
	cylinder.bottom_radius = 0.4
	cylinder.height = 1.0
	mesh_instance.mesh = cylinder
	
	# Material je nach Type
	var mat = StandardMaterial3D.new()
	match tower.type:
		"basic":
			mat.albedo_color = Color.STEEL_BLUE
		"sniper":
			mat.albedo_color = Color.DARK_SLATE_GRAY
		"rapid":
			mat.albedo_color = Color.ORANGE_RED
	
	mesh_instance.material_override = mat
	mesh_instance.position = tower.position
	
	add_child(mesh_instance)
	tower_meshes[tower.id] = mesh_instance
	
	# Range indicator (optional debug)
	_create_range_indicator(tower, mesh_instance)

# Range Visualisierung
func _create_range_indicator(tower: TowerData, parent: Node3D):
	var immediate = MeshInstance3D.new()
	immediate.mesh = ImmediateMesh.new()
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.2, 0.8, 1.0, 0.2)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	immediate.material_override = mat
	
	var imesh = immediate.mesh as ImmediateMesh
	imesh.clear_surfaces()
	imesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	
	var segments = 32
	for i in range(segments + 1):
		var angle = (float(i) / segments) * TAU
		var x = cos(angle) * tower.range
		var z = sin(angle) * tower.range
		imesh.surface_add_vertex(Vector3(x, 0.1, z))
	
	imesh.surface_end()
	parent.add_child(immediate)

# Update alle Türme
func _process(delta: float):
	for tower in towers:
		_update_tower(tower, delta)

# Update einzelnen Turm
func _update_tower(tower: TowerData, delta: float):
	# Attack Timer
	tower.attack_timer -= delta
	
	# Finde Target mit Spatial Hash
	var target = enemy_manager.spatial_hash.query_nearest(tower.position, tower.range)
	tower.current_target = target
	
	# Schieße wenn bereit und Target vorhanden
	if target != null and tower.attack_timer <= 0.0:
		_tower_shoot(tower, target)
		tower.attack_timer = 1.0 / tower.attack_speed
	
	# Rotiere Turm zum Target (optional, für Visuals)
	if target != null and tower_meshes.has(tower.id):
		var mesh = tower_meshes[tower.id]
		var direction = target.position - tower.position
		if direction.length() > 0.01:
			mesh.look_at(target.position, Vector3.UP)

# Turm schießt auf Ziel
func _tower_shoot(tower: TowerData, target: EnemyData):
	# Trigger Hooks (für später Crafting System)
	for hook in tower.on_shoot_hooks:
		hook.call(tower, target)
	
	# Instant Hit für jetzt (später: Projektile)
	var final_damage = tower.damage
	
	# Apply modifiers
	if tower.modifiers.has("damage_multiplier"):
		final_damage *= tower.modifiers["damage_multiplier"]
	
	# Damage Enemy
	enemy_manager.damage_enemy(target, final_damage)
	
	# Visual Feedback (einfacher Beam)
	_create_shoot_effect(tower.position, target.position)
	
	# On Hit Hooks
	for hook in tower.on_hit_hooks:
		hook.call(tower, target)
	
	# Check Kill
	if target.health <= 0:
		for hook in tower.on_kill_hooks:
			hook.call(tower, target)

# Shoot Effect Visualisierung
func _create_shoot_effect(from: Vector3, to: Vector3):
	var line = MeshInstance3D.new()
	line.mesh = ImmediateMesh.new()
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.YELLOW
	mat.emission_enabled = true
	mat.emission = Color.YELLOW
	mat.emission_energy_multiplier = 3.0
	line.material_override = mat
	
	var imesh = line.mesh as ImmediateMesh
	imesh.surface_begin(Mesh.PRIMITIVE_LINES)
	imesh.surface_add_vertex(from + Vector3(0, 0.5, 0))
	imesh.surface_add_vertex(to + Vector3(0, 0.5, 0))
	imesh.surface_end()
	
	add_child(line)
	
	# Fade out and remove
	var tween = create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.2)
	tween.tween_callback(line.queue_free)
