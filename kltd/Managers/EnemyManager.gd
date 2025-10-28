# ============================================================================
# EnemyManager.gd
# Verwaltet alle Gegner und rendert sie mit MultiMesh
# ============================================================================
class_name EnemyManager
extends Node

var enemies: Array[EnemyData] = []
var next_enemy_id: int = 0
var flow_field: FlowField

# Spatial Hash für schnelle Lookups
var spatial_hash: SpatialHash

# MultiMesh für Performance
var multimesh_instance: MultiMeshInstance3D
var multimesh: MultiMesh

func _init(p_flow_field: FlowField):
	flow_field = p_flow_field
	spatial_hash = SpatialHash.new()
	spatial_hash.cell_size = 2.0  # Anpassen je nach Turm-Range

func _ready():
	# MultiMesh Setup für ultra-performantes Rendering
	multimesh_instance = MultiMeshInstance3D.new()
	multimesh = MultiMesh.new()
	
	# Basis Mesh (einfacher Würfel, später durch Model ersetzen)
	var box = BoxMesh.new()
	box.size = Vector3(0.5, 0.8, 0.5)
	multimesh.mesh = box
	
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true  # WICHTIG: Farben aktivieren!
	multimesh.instance_count = 0  # Wird dynamisch angepasst
	
	# Material
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color.RED
	mat.vertex_color_use_as_albedo = true  # Vertex Colors verwenden
	multimesh_instance.material_override = mat
	
	multimesh_instance.multimesh = multimesh
	add_child(multimesh_instance)

# Spawne einen neuen Gegner
func spawn_enemy(world_pos: Vector3, enemy_type: String = "normal") -> EnemyData:
	var enemy = EnemyData.new(next_enemy_id, world_pos, enemy_type)
	next_enemy_id += 1
	enemies.append(enemy)
	
	# Ins Spatial Hash einfügen
	spatial_hash.insert(enemy)
	
	# MultiMesh erweitern
	multimesh.instance_count = enemies.size()
	
	return enemy

# Update alle Gegner
func _process(delta: float):
	for i in range(enemies.size()):
		_update_enemy(enemies[i], delta, i)

# Update einzelnen Gegner
func _update_enemy(enemy: EnemyData, delta: float, index: int):
	var old_position = enemy.position
	
	# Hole Bewegungsrichtung aus FlowField
	var direction = flow_field.get_flow_direction(enemy.position)
	
	# Type-spezifische Logik
	match enemy.type:
		"teleporter":
			enemy.special_timer -= delta
			if enemy.special_timer <= 0.0:
				# Teleport 2 Einheiten vorwärts
				enemy.position += direction * 2.0
				enemy.special_timer = 5.0  # Cooldown reset
	
	# Separation: Halte Abstand zu anderen Gegnern (jetzt mit Spatial Hash!)
	var separation_force = Vector3.ZERO
	var separation_radius = 0.6
	var separation_strength = 2.0
	
	# NUR nahe Gegner checken statt alle!
	var nearby_enemies = spatial_hash.query_radius(enemy.position, separation_radius)
	
	for other in nearby_enemies:
		if other == enemy:
			continue
		
		var to_other = other.position - enemy.position
		var distance = to_other.length()
		
		if distance < separation_radius and distance > 0.01:
			separation_force -= to_other.normalized() / distance * separation_strength
	
	# Kombiniere FlowField Direction mit Separation
	var final_direction = direction + separation_force
	
	# Wenn blockiert, verlangsame
	var speed_multiplier = 1.0
	if separation_force.length() > 1.0:
		speed_multiplier = 0.3
	
	# Normale Bewegung
	if final_direction.length() > 0.01:
		final_direction = final_direction.normalized()
		enemy.position += final_direction * enemy.speed * delta * speed_multiplier
	
	# Update Spatial Hash Position
	spatial_hash.update_position(enemy, old_position)
	
	# Update MultiMesh Transform
	var transform = Transform3D()
	transform.origin = enemy.position
	
	# Rotation in Bewegungsrichtung
	if final_direction.length() > 0.01:
		transform = transform.looking_at(enemy.position + final_direction, Vector3.UP)
	
	multimesh.set_instance_transform(index, transform)
	
	# Farbe basierend auf Health
	var health_percent = enemy.health / enemy.max_health
	var color = Color.RED.lerp(Color.GREEN, health_percent)
	multimesh.set_instance_color(index, color)

# Gegner entfernen (z.B. bei Tod oder Ziel erreicht)
func remove_enemy(enemy: EnemyData):
	var idx = enemies.find(enemy)
	if idx != -1:
		spatial_hash.remove(enemy)
		enemies.remove_at(idx)
		multimesh.instance_count = enemies.size()

# Damage an Gegner
func damage_enemy(enemy: EnemyData, damage: float, damage_type: String = "physical"):
	# Resistenzen anwenden
	var final_damage = damage
	if enemy.resistances.has(damage_type):
		final_damage *= (1.0 - enemy.resistances[damage_type])
	
	# Armor reduziert Schaden
	final_damage = max(0, final_damage - enemy.armor)
	
	enemy.health -= final_damage
	
	if enemy.health <= 0:
		remove_enemy(enemy)

# Spawne eine Welle von Gegnern
func spawn_wave(count: int, spawn_pos: Vector3, enemy_type: String = "normal"):
	for i in range(count):
		# Spawne mit kleinem Offset damit sie nicht alle übereinander sind
		var offset = Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
		spawn_enemy(spawn_pos + offset, enemy_type)
