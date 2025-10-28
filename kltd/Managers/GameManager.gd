# ============================================================================
# USAGE EXAMPLE - GameManager.gd
# ============================================================================
extends Node3D

@export var goal_position: Vector3 = Vector3(14, 0, 8)
@export var spawn_position: Vector3 = Vector3(-14, 0, -8)
@export var initial_enemy_count: int = 100

var flow_field: FlowField
var enemy_manager: EnemyManager
var tower_manager: TowerManager
var debug_mesh: MeshInstance3D

func _ready():
	# FlowField erstellen
	flow_field = FlowField.new()
	add_child(flow_field)
	
	# Ziel setzen
	flow_field.set_goal(goal_position)
	
	# Enemy Manager erstellen - WICHTIG: FlowField übergeben!
	enemy_manager = EnemyManager.new(flow_field)
	enemy_manager.name = "EnemyManager"
	add_child(enemy_manager)
	
	# Tower Manager erstellen
	tower_manager = TowerManager.new(enemy_manager, flow_field)
	tower_manager.name = "TowerManager"
	add_child(tower_manager)
	
	# Debug Visualisierung (optional)
	debug_mesh = MeshInstance3D.new()
	debug_mesh.mesh = ImmediateMesh.new()
	
	# Material mit Emission für bessere Sichtbarkeit
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.YELLOW
	mat.emission_enabled = true
	mat.emission = Color.YELLOW
	mat.emission_energy_multiplier = 2.0
	debug_mesh.material_override = mat
	
	add_child(debug_mesh)
	flow_field.debug_draw_flow_field(debug_mesh.mesh)
	
	# Spawne Gegner nach einem Frame
	call_deferred("_spawn_initial_enemies")
	
	# Test: Platziere ein paar Türme
	call_deferred("_place_test_towers")

func _spawn_initial_enemies():
	print("Spawning ", initial_enemy_count, " enemies at ", spawn_position)
	enemy_manager.spawn_wave(initial_enemy_count, spawn_position, "normal")
	print("Total enemies: ", enemy_manager.enemies.size())

func _place_test_towers():
	# Erste horizontale Linie mit Lücke ganz rechts
	for x in range(-10, 8):  # Lücke bei x=8
		tower_manager.place_tower(Vector3(x, 0, -3), "basic")
	
	# Zweite horizontale Linie mit Lücke ganz links (gespiegelt)
	for x in range(-7, 11):  # Lücke bei x=-8
		tower_manager.place_tower(Vector3(x, 0, 3), "rapid")
	
	print("Placed zigzag maze with ", tower_manager.towers.size(), " towers")

# Für manuelles Platzieren (später mit Input)
func place_tower(world_pos: Vector3, tower_type: String = "basic"):
	tower_manager.place_tower(world_pos, tower_type)
	# FlowField wird automatisch im TowerManager updated

func remove_tower(world_pos: Vector3):
	# Finde Turm an Position
	for tower in tower_manager.towers:
		if tower.position.distance_to(world_pos) < 0.5:
			tower_manager.remove_tower(tower)
			break
