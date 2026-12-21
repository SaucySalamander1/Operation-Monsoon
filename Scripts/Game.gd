extends Node3D

# Godot 4 migration of Operation_Monsoon_Updated(1).py.
# Original game coordinates X/Y/Z map to Godot X/Z/Y respectively.
const MAP := 600.0
const SKID := 14.0
const BODY_R := 18.0
const PICK_RANGE := 70.0
const PICK_HEIGHT := 80.0
const MOVE_SPEED := 165.0
const CLIMB_SPEED := 105.0
const GLIDE := 0.62
const FUEL_MAX := 100.0
const WATER_START := 6.0
const REFUEL_RATE := 35.0
const WINCH_TIME := 1.2
const SAFE := Vector2(-480.0, -480.0)
const SAFE_HALF := 85.0
const SAFE_TOP := 70.0
const ROOFS: Array[Color] = [Color("cc8c59"), Color("99b3bf"), Color("d9bf80"), Color("b37373"), Color("8cb380"), Color("bfa6cc")]
const LEVELS := [
 {"name":"Level 1 - Village", "seed":11, "villagers":3, "distance":Vector2(250,520), "empty":3, "towers":0, "trees":8, "ceiling":230.0, "rise":0.20, "limit":150.0, "burn":1.6, "wind":6.0},
 {"name":"Level 2 - Bazaar", "seed":23, "villagers":5, "distance":Vector2(420,820), "empty":3, "towers":5, "trees":18, "ceiling":180.0, "rise":0.24, "limit":200.0, "burn":2.0, "wind":10.0},
 {"name":"Level 3 - Town", "seed":37, "villagers":6, "distance":Vector2(600,1150), "empty":4, "towers":10, "trees":28, "ceiling":150.0, "rise":0.25, "limit":240.0, "burn":2.3, "wind":14.0}
]

var level_index := 0
var houses: Array[Dictionary] = []
var trees: Array[Dictionary] = []
var waiting: Array[int] = []
var carrying: Array[int] = []
var pos := Vector3(SAFE.x, SAFE_TOP + SKID, SAFE.y)
var velocity := Vector3.ZERO
var yaw := 0.0
var fuel := FUEL_MAX
var water := WATER_START
var time_left := 150.0
var score := 0
var wind_angle := 45.0
var rotor_angle := 0.0
var clock := 0.0
var winch_index := -1
var winch_progress := 0.0
var drop_progress := -1.0
var paused := false
var game_over := false
var won := false
var crash := false
var night_mode := false
var camera_mode := 0
var screen := "menu"
var message := "Rescue all villagers!"
var message_timer := 4.0
var world_root: Node3D
var helicopter: Node3D
var rotor: Node3D
var camera: Camera3D
var hud: Label
var menu_panel: PanelContainer
var menu_label: Label
var status_label: Label
var flood_plane: MeshInstance3D
var rain_rng := RandomNumberGenerator.new()

func _ready() -> void:
	_build_interface()
	_build_world()
	reset_level(0)
	show_menu()

func _process(dt: float) -> void:
	clock += dt
	rotor_angle = fmod(rotor_angle + 900.0 * dt, 360.0)
	if rotor != null:
		rotor.rotation.y = deg_to_rad(rotor_angle)
	if screen == "play":
		_update_game(dt)
	_update_camera(dt)
	_update_hud()

func _build_interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	hud = Label.new()
	hud.position = Vector2(22, 18)
	hud.add_theme_font_size_override("font_size", 19)
	hud.add_theme_color_override("font_color", Color.WHITE)
	hud.add_theme_color_override("font_shadow_color", Color.BLACK)
	hud.add_theme_constant_override("shadow_offset_x", 2)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(hud)
	menu_panel = PanelContainer.new()
	menu_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu_panel.custom_minimum_size = Vector2(440, 300)
	root.add_child(menu_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	menu_panel.add_child(vb)
	menu_label = Label.new()
	menu_label.text = "OPERATION MONSOON\n3D FLOOD RESCUE SIMULATOR"
	menu_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_label.add_theme_font_size_override("font_size", 26)
	vb.add_child(menu_label)
	var start := Button.new()
	start.text = "Start / Continue Mission"
	start.pressed.connect(_on_start)
	vb.add_child(start)
	var help := Button.new()
	help.text = "Controls & Help"
	help.pressed.connect(_on_help)
	vb.add_child(help)
	var quit := Button.new()
	quit.text = "Quit"
	quit.pressed.connect(func(): get_tree().quit())
	vb.add_child(quit)
	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(status_label)

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "GeneratedWorld"
	add_child(world_root)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.65, 0.72, 0.8)
	environment.ambient_light_energy = 0.8
	env.environment = environment
	world_root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.3
	world_root.add_child(sun)
	camera = Camera3D.new()
	camera.fov = 60
	world_root.add_child(camera)
	_build_helicopter()
	_build_rain()

func _build_rain() -> void:
	var rain := GPUParticles3D.new()
	rain.name = "MonsoonRain"
	rain.amount = 900
	rain.lifetime = 2.0
	rain.visibility_aabb = AABB(Vector3(-700, -100, -700), Vector3(1400, 700, 1400))
	var particle_material := ParticleProcessMaterial.new()
	particle_material.direction = Vector3(-0.2, -1.0, 0.12)
	particle_material.spread = 7.0
	particle_material.initial_velocity_min = 260.0
	particle_material.initial_velocity_max = 360.0
	particle_material.gravity = Vector3(0, -25, 0)
	rain.process_material = particle_material
	var streak := QuadMesh.new()
	streak.size = Vector2(0.25, 4.0)
	var streak_material := StandardMaterial3D.new()
	streak_material.albedo_color = Color(0.72, 0.84, 0.94, 0.55)
	streak_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.material = streak_material
	rain.draw_pass_1 = streak
	rain.position = Vector3(0, 250, 0)
	world_root.add_child(rain)

func _build_helicopter() -> void:
	helicopter = Node3D.new()
	world_root.add_child(helicopter)
	var body := _mesh_box(Vector3(22, 16, 34), Color("d92323"))
	body.position = Vector3(0, 0, 0)
	helicopter.add_child(body)
	var cockpit := _mesh_sphere(8.0, Color("a9d9ed"))
	cockpit.position = Vector3(0, 3, 17)
	helicopter.add_child(cockpit)
	var tail := _mesh_box(Vector3(6, 6, 48), Color("c51d1d"))
	tail.position = Vector3(0, 0, -35)
	helicopter.add_child(tail)
	var skid_mat := Color("252a30")
	for side in [-1, 1]:
		var skid := _mesh_box(Vector3(3, 2, 42), skid_mat)
		skid.position = Vector3(side * 12, -13, -1)
		helicopter.add_child(skid)
	var mast := _mesh_box(Vector3(3, 8, 3), Color("333333"))
	mast.position.y = 12
	helicopter.add_child(mast)
	rotor = Node3D.new()
	rotor.position.y = 17
	helicopter.add_child(rotor)
	var blade_a := _mesh_box(Vector3(76, 1, 4), Color("202020"))
	rotor.add_child(blade_a)
	var blade_b := _mesh_box(Vector3(4, 1, 76), Color("202020"))
	rotor.add_child(blade_b)
	var ladder := _mesh_box(Vector3(2, 55, 2), Color("e5e5e5"))
	ladder.position = Vector3(13, -35, 0)
	ladder.name = "RescueLadder"
	helicopter.add_child(ladder)

func _mesh_box(size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = _material(color)
	return node

func _mesh_sphere(radius: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	node.mesh = mesh
	node.material_override = _material(color)
	return node

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.78
	return mat

func _clear_generated() -> void:
	for child in world_root.get_children():
		if child != camera and child is not WorldEnvironment and child is not DirectionalLight3D:
			if child != helicopter:
				child.queue_free()

func reset_level(index: int = -1) -> void:
	if index >= 0:
		level_index = clampi(index, 0, LEVELS.size() - 1)
	var cfg: Dictionary = LEVELS[level_index]
	_generate_level()
	pos = Vector3(SAFE.x, SAFE_TOP + SKID, SAFE.y)
	velocity = Vector3.ZERO
	yaw = 0.0
	fuel = FUEL_MAX
	water = WATER_START
	time_left = cfg.limit
	score = 0
	carrying.clear()
	winch_index = -1
	winch_progress = 0.0
	drop_progress = -1.0
	wind_angle = 45.0
	paused = false
	game_over = false
	won = false
	crash = false
	message = "Rescue all villagers!"
	message_timer = 4.0
	helicopter.visible = true
	screen = "play"

func _generate_level() -> void:
	_clear_generated()
	houses.clear()
	trees.clear()
	waiting.clear()
	var cfg: Dictionary = LEVELS[level_index]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.seed)
	var taken: Array[Dictionary] = [{"p":SAFE, "r":150.0}]
	for i in range(int(cfg.villagers)):
		var spot := _free_spot(rng, taken, 90.0, cfg.distance.x, cfg.distance.y)
		var roof := 55.0 + 50.0 * float(i) / maxf(1.0, float(cfg.villagers - 1))
		_add_house(spot, Vector2(rng.randi_range(70,90),70), roof, ROOFS[i % ROOFS.size()], false)
		waiting.append(houses.size() - 1)
	for i in range(int(cfg.towers)):
		var spot := _free_spot(rng, taken, 75.0, 0.0, 9999.0)
		_add_house(spot, Vector2(60,60), rng.randf_range(cfg.ceiling + 20.0,cfg.ceiling + 70.0), Color("8c94a8"), true)
	for i in range(int(cfg.empty)):
		var spot := _free_spot(rng, taken, 80.0, 0.0, 9999.0)
		_add_house(spot, Vector2(60,60), rng.randf_range(45.0,80.0), Color("a6a68c"), false)
	_build_road_network()
	# Populate every level with a dense mix of homes and trees between rescue sites.
	for i in range(72):
		var spot := _free_spot(rng, taken, 42.0, 0.0, 9999.0)
		if spot == Vector2.ZERO:
			continue
		if i % 4 == 0:
			_add_tree(spot, rng)
		else:
			_add_house(spot, Vector2(rng.randf_range(48,76), rng.randf_range(48,76)), rng.randf_range(32,82), ROOFS[rng.randi_range(0, ROOFS.size()-1)], false)
	for i in range(int(cfg.trees)):
		var spot := _free_spot(rng, taken, 38.0, 0.0, 9999.0)
		if spot != Vector2.ZERO:
			_add_tree(spot, rng)
	_build_terrain()
	_build_base()

func _build_road_network() -> void:
	for x in [-420.0, -210.0, 0.0, 210.0, 420.0]:
		var road := _mesh_box(Vector3(34, 0.8, MAP * 2.0), Color("343b40"))
		road.position = Vector3(x, 0.15, 0)
		world_root.add_child(road)
	for z in [-420.0, -210.0, 0.0, 210.0, 420.0]:
		var road := _mesh_box(Vector3(MAP * 2.0, 0.8, 30), Color("3b4246"))
		road.position = Vector3(0, 0.15, z)
		world_root.add_child(road)

func _add_tree(spot: Vector2, rng: RandomNumberGenerator) -> void:
	var trunk_height := rng.randf_range(30.0, 48.0)
	var radius := rng.randf_range(18.0, 28.0)
	trees.append({"p":spot, "trunk":trunk_height, "radius":radius})
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 3.0
	trunk_mesh.bottom_radius = 5.0
	trunk_mesh.height = trunk_height
	trunk.mesh = trunk_mesh
	trunk.material_override = _material(Color("65432d"))
	trunk.position = Vector3(spot.x, trunk_height / 2.0, spot.y)
	world_root.add_child(trunk)
	for offset in [Vector3.ZERO, Vector3(radius * 0.5, -3, 0), Vector3(-radius * 0.45, -2, radius * 0.3)]:
		var crown := _mesh_sphere(radius * (1.0 if offset == Vector3.ZERO else 0.72), Color(["285c35", "347444", "416f3b"][rng.randi_range(0,2)]))
		crown.position = Vector3(spot.x, trunk_height + radius * 0.45, spot.y) + offset
		world_root.add_child(crown)

func _free_spot(rng: RandomNumberGenerator, taken: Array[Dictionary], radius: float, nearest: float, farthest: float) -> Vector2:
	for attempt in range(5000):
		var p := Vector2(rng.randf_range(-MAP + 60, MAP - 60), rng.randf_range(-MAP + 60, MAP - 60))
		var distance := p.distance_to(SAFE)
		if distance < nearest or distance > farthest:
			continue
		var free := true
		for item in taken:
			if p.distance_to(item.p) <= radius + item.r:
				free = false
				break
		if free:
			taken.append({"p":p, "r":radius})
			return p
	return Vector2.ZERO

func _add_house(p: Vector2, footprint: Vector2, height: float, color: Color, tower: bool) -> void:
	var is_survivor := not tower and houses.size() < int(LEVELS[level_index].villagers)
	houses.append({"p":p, "size":footprint, "height":height, "tower":tower})
	var building := _mesh_box(Vector3(footprint.x, height, footprint.y), color)
	building.position = Vector3(p.x, height / 2.0, p.y)
	world_root.add_child(building)
	var roof := _mesh_box(Vector3(footprint.x + 8, 4, footprint.y + 8), Color("713c32"))
	roof.position = Vector3(p.x, height + 2, p.y)
	world_root.add_child(roof)
	if not tower and height < 130.0:
		var window := _mesh_box(Vector3(18, 17, 2), Color("47718f"))
		window.position = Vector3(p.x, height - 20, p.y + footprint.y / 2.0 + 1)
		world_root.add_child(window)
	if is_survivor:
		_add_human(Vector3(p.x, height + 4, p.y), false)
		var beacon := _mesh_box(Vector3(5, 30, 5), Color("ffe22b"))
		beacon.position = Vector3(p.x, height + 37, p.y)
		world_root.add_child(beacon)

func _add_human(at: Vector3, celebrating: bool) -> Node3D:
	var person := Node3D.new()
	person.position = at
	world_root.add_child(person)
	var shirt_color := Color("278c55") if celebrating else Color("e77a27")
	var torso := _mesh_box(Vector3(8, 13, 5), shirt_color)
	torso.position.y = 10
	person.add_child(torso)
	var head := _mesh_sphere(4.0, Color("c98b62"))
	head.position.y = 20
	person.add_child(head)
	for side in [-1.0, 1.0]:
		var arm := _mesh_box(Vector3(3, 11, 3), Color("c98b62"))
		arm.position = Vector3(side * 6.0, 13, 0)
		arm.rotation.z = deg_to_rad(-22.0 * side)
		person.add_child(arm)
		var leg := _mesh_box(Vector3(3.5, 10, 4), Color("263c56"))
		leg.position = Vector3(side * 2.2, 1, 0)
		person.add_child(leg)
	if celebrating:
		for side in [-1.0, 1.0]:
			var raised_arm := _mesh_box(Vector3(3, 13, 3), Color("c98b62"))
			raised_arm.position = Vector3(side * 7.0, 20, 0)
			raised_arm.rotation.z = deg_to_rad(55.0 * side)
			person.add_child(raised_arm)
	return person

func _build_terrain() -> void:
	var ground := _mesh_box(Vector3(MAP * 2, 3, MAP * 2), Color("638b55"))
	ground.position = Vector3(0, -1.5, 0)
	world_root.add_child(ground)
	# A broad flood plane rises as the mission clock advances.
	flood_plane = _mesh_box(Vector3(MAP * 2, 1, MAP * 2), Color("367fa8"))
	flood_plane.name = "FloodPlane"
	flood_plane.position = Vector3(0, water, 0)
	world_root.add_child(flood_plane)

func _build_base() -> void:
	var pad := _mesh_box(Vector3(SAFE_HALF * 2, 4, SAFE_HALF * 2), Color("77796f"))
	pad.position = Vector3(SAFE.x, SAFE_TOP - 2, SAFE.y)
	world_root.add_child(pad)
	for offset in [Vector3(-22,0,0), Vector3(22,0,0), Vector3(0,0,0)]:
		var mark := _mesh_box(Vector3(9, 1, 62) if offset.x != 0 else Vector3(40,1,9), Color("ffdf25"))
		mark.position = Vector3(SAFE.x + offset.x, SAFE_TOP + 0.6, SAFE.y + offset.z)
		world_root.add_child(mark)

func _update_game(dt: float) -> void:
	if paused or game_over:
		return
	message_timer -= dt
	time_left = maxf(0.0, time_left - dt)
	water += float(LEVELS[level_index].rise) * dt
	if is_instance_valid(flood_plane):
		flood_plane.position.y = water
	fuel = maxf(0.0, fuel - float(LEVELS[level_index].burn) * dt)
	if crash:
		yaw += 540.0 * dt
		pos.y -= 90.0 * dt
		if pos.y - SKID <= water:
			pos.y = water + SKID
			crash = false
		return
	rotor_angle = fmod(rotor_angle + 900.0 * dt, 360.0)
	if drop_progress >= 0.0:
		drop_progress += dt / (WINCH_TIME * 1.8)
		if drop_progress >= 1.0:
			_finish_drop()
	elif winch_index >= 0:
		winch_progress += dt / (WINCH_TIME * 1.8)
		if winch_progress >= 1.0:
			carrying.append(winch_index)
			winch_index = -1
			_say("%d rescued aboard. Continue or return to H." % carrying.size())
	else:
		pos += velocity * dt
		velocity *= exp(-dt / GLIDE)
		var landed := _over_safe(pos) and pos.y - SKID <= SAFE_TOP + 0.5
		if not landed:
			var angle := deg_to_rad(wind_angle)
			var gust := float(LEVELS[level_index].wind) * (1.0 + 0.55 * sin(clock * 1.7) + 0.25 * sin(clock * 3.9))
			gust_strength = gust
			pos.x += cos(angle) * gust * dt
			pos.z += sin(angle) * gust * dt
		pos.x = clampf(pos.x, -MAP, MAP)
		pos.z = clampf(pos.z, -MAP, MAP)
		pos.y = minf(pos.y, float(LEVELS[level_index].ceiling) + SKID)
		if _over_safe(pos):
			pos.y = maxf(SAFE_TOP + SKID, pos.y)
		else:
			pos.y = maxf(0.0, pos.y)
		for h in houses:
			if absf(pos.x - h.p.x) < h.size.x / 2.0 + BODY_R and absf(pos.z - h.p.y) < h.size.y / 2.0 + BODY_R and pos.y - SKID < h.height:
				if pos.y - SKID > h.height - 5.0:
					pos.y = h.height + SKID
	if _over_safe(pos) and pos.y - SKID <= SAFE_TOP + 0.5 and fuel < FUEL_MAX:
		fuel = minf(FUEL_MAX, fuel + REFUEL_RATE * dt)
		_say("Refuelling at base...", 1.0)
	var reason := _collision_reason()
	if reason != "" and not _busy():
		_end_game(reason, false, true)
	elif fuel <= 0.0:
		_end_game("Out of fuel!", false, true)
	elif _flood_reached_survivor():
		_end_game("The flood reached a villager!")
	elif time_left <= 0.0:
		_end_game("Time is up!")
	helicopter.position = pos
	helicopter.rotation.y = deg_to_rad(yaw)

func _collision_reason() -> String:
	for h in houses:
		if absf(pos.x - h.p.x) < h.size.x / 2.0 + BODY_R and absf(pos.z - h.p.y) < h.size.y / 2.0 + BODY_R and pos.y - SKID < h.height:
			return "Crashed into a house!"
	for t in trees:
		if Vector2(pos.x, pos.z).distance_to(t.p) < t.radius + BODY_R and pos.y - SKID < t.trunk + 1.6 * t.radius:
			return "Crashed into a tree!"
	if not _over_safe(pos) and pos.y - SKID <= water:
		return "Crashed into the flood water!"
	return ""

func _flood_reached_survivor() -> bool:
	for index in waiting:
		if water >= houses[index].height:
			return true
	return false

func _over_safe(p: Vector3) -> bool:
	return absf(p.x - SAFE.x) <= SAFE_HALF and absf(p.z - SAFE.y) <= SAFE_HALF

func _busy() -> bool:
	return winch_index >= 0 or drop_progress >= 0.0

func _finish_drop() -> void:
	var count := carrying.size()
	carrying.clear()
	drop_progress = -1.0
	score += count
	fuel = FUEL_MAX
	# Show the rescued people celebrating together at the safe helipad.
	for i in range(count):
		var angle := TAU * float(i) / maxf(1.0, float(count))
		_add_human(Vector3(SAFE.x + cos(angle) * 42.0, SAFE_TOP + 3.0, SAFE.y + sin(angle) * 42.0), true)
	_say("%d survivors are home! They're celebrating! Fuel refilled." % count, 3.5)
	if score == int(LEVELS[level_index].villagers):
		_end_game("Level %d complete!" % (level_index + 1), true)

func _end_game(result: String, victory: bool = false, crashed: bool = false) -> void:
	game_over = true
	won = victory
	crash = crashed
	message = result
	message_timer = 999.0
	winch_index = -1
	drop_progress = -1.0
	status_label.text = result + ("\nPress Enter for next level." if victory and level_index < 2 else "\nPress R to retry or Esc for menu.")
	menu_panel.visible = true
	menu_label.text = "MISSION COMPLETE" if victory else "MISSION FAILED"

func _say(text: String, duration: float = 2.5) -> void:
	message = text
	message_timer = duration

func _rescue_or_drop() -> void:
	if game_over or paused or _busy():
		return
	var bottom := pos.y - SKID
	if not carrying.is_empty() and _over_safe(pos):
		if bottom - SAFE_TOP > PICK_HEIGHT:
			_say("Too high. Come down to the landing pad.")
		else:
			drop_progress = 0.0
			velocity = Vector3.ZERO
			_say("Lowering all %d rescued villagers..." % carrying.size())
		return
	var best := -1
	var best_distance := PICK_RANGE + 1.0
	for i in waiting:
		var h: Dictionary = houses[i]
		var distance := Vector2(pos.x, pos.z).distance_to(h.p)
		if distance <= PICK_RANGE and distance < best_distance:
			best = i
			best_distance = distance
	if best < 0:
		_say("Move close to a marked survivor, then deploy the ladder.")
	elif bottom - houses[best].height > PICK_HEIGHT:
		_say("Too high. Descend until the ladder can reach the roof.")
	else:
		waiting.erase(best)
		winch_index = best
		winch_progress = 0.0
		velocity = Vector3.ZERO
		_say("Rescue ladder deployed. Survivor is climbing aboard!")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ESCAPE:
			if screen == "play":
				paused = true
				show_menu()
			else:
				menu_panel.visible = false
				screen = "play"
				paused = false
			return
		if screen != "play":
			return
		if key.keycode == KEY_W or key.keycode == KEY_S:
			if not game_over and not paused and not _busy():
				var direction := -1.0 if key.keycode == KEY_W else 1.0
				velocity.x = sin(deg_to_rad(yaw)) * MOVE_SPEED * direction
				velocity.z = cos(deg_to_rad(yaw)) * MOVE_SPEED * direction
		elif key.keycode == KEY_A:
			yaw += 6.0
		elif key.keycode == KEY_D:
			yaw -= 6.0
		elif key.keycode == KEY_E or key.keycode == KEY_UP:
			velocity.y = CLIMB_SPEED
		elif key.keycode == KEY_Q or key.keycode == KEY_DOWN:
			velocity.y = -CLIMB_SPEED
		elif key.keycode == KEY_SPACE:
			_rescue_or_drop()
		elif key.keycode == KEY_V:
			camera_mode = (camera_mode + 1) % 3
		elif key.keycode == KEY_N:
			night_mode = not night_mode
			RenderingServer.set_default_clear_color(Color("101a35") if night_mode else Color("78b5d2"))
		elif key.keycode == KEY_P and not game_over:
			paused = not paused
		elif key.keycode == KEY_R:
			reset_level()
		elif key.keycode == KEY_ENTER and won and level_index < 2:
			reset_level(level_index + 1)
		elif key.keycode == KEY_LEFT:
			wind_angle = fmod(wind_angle + 15.0, 360.0)
		elif key.keycode == KEY_RIGHT:
			wind_angle = fmod(wind_angle - 15.0, 360.0)
	elif event is InputEventMouseButton and event.pressed:
		var mouse := event as InputEventMouseButton
		if screen == "play" and mouse.button_index == MOUSE_BUTTON_LEFT:
			_rescue_or_drop()
		elif screen == "play" and mouse.button_index == MOUSE_BUTTON_RIGHT:
			camera_mode = (camera_mode + 1) % 3

func _update_camera(dt: float) -> void:
	if camera == null or helicopter == null:
		return
	var forward := Vector3(sin(deg_to_rad(yaw)), 0.0, cos(deg_to_rad(yaw)))
	var desired_position: Vector3
	var target: Vector3
	if screen != "play":
		desired_position = Vector3(950, 650, 950)
		target = Vector3.ZERO
	elif camera_mode == 0:
		# Third-person chase: elevated, behind the helicopter, with enough
		# distance to see the rescue area and the helicopter at once.
		desired_position = pos - forward * 155.0 + Vector3(0, 92, 0)
		target = pos + forward * 72.0 + Vector3(0, -8, 0)
	elif camera_mode == 1:
		# Cockpit view: place the camera just above the cabin and look forward.
		desired_position = pos + Vector3(0, 7.0, 0) + forward * 5.0
		target = desired_position + forward * 180.0 + Vector3(0, -8.0, 0)
	else:
		# Overhead map view follows the aircraft instead of a fixed world point.
		desired_position = pos + Vector3(0, 390.0, 0) - forward * 8.0
		target = pos + Vector3(0, -35.0, 0)
	var blend := 1.0 - exp(-maxf(dt, 0.0) * (7.5 if camera_mode == 1 else 4.0))
	camera.position = camera.position.lerp(desired_position, blend)
	camera.look_at(target, Vector3.UP)
	helicopter.position = pos
	helicopter.rotation.y = deg_to_rad(yaw)

func _update_hud() -> void:
	if hud == null:
		return
	if screen == "play":
		hud.text = "%s   |   Time: %ds   |   Fuel: %d%%   |   Flood: %.1fm\nRescued: %d/%d   |   Aboard: %d   |   Wind: %d°   |   View: %s\nW/S Fly  A/D Turn  E/Q Lift  Space/Click Rescue or Drop  ←/→ Wind  V View  N Night  P Pause  R Retry  Esc Menu" % [LEVELS[level_index].name, int(time_left), int(fuel), water, score, int(LEVELS[level_index].villagers), carrying.size(), int(wind_angle), ["Third-person chase", "Cockpit / FPP", "Overhead map"][camera_mode]]
		if paused:
			hud.text += "\nPAUSED — press P to resume"
		elif message_timer > 0.0:
			hud.text += "\n" + message
		elif not game_over and not _busy():
			var hint := _action_hint()
			if hint != "": hud.text += "\n" + hint
	else:
		hud.text = "OPERATION MONSOON — 3D FLOOD RESCUE SIMULATOR"

func _action_hint() -> String:
	var bottom := pos.y - SKID
	if not carrying.is_empty() and _over_safe(pos):
		return "Press Space to drop off all %d" % carrying.size() if bottom - SAFE_TOP <= PICK_HEIGHT else "Descend (Q) to unload at the H pad"
	for i in waiting:
		var h: Dictionary = houses[i]
		if Vector2(pos.x, pos.z).distance_to(h.p) <= PICK_RANGE:
			return "Press Space to rescue survivor" if bottom - h.height <= PICK_HEIGHT else "Descend (Q) to rescue"
	return "%d survivor(s) aboard — return to H" % carrying.size() if not carrying.is_empty() else "Locate the yellow survivor markers"

func show_menu() -> void:
	screen = "menu"
	menu_panel.visible = true
	menu_label.text = "OPERATION MONSOON\n3D FLOOD RESCUE SIMULATOR"
	status_label.text = "Three missions • Rescue survivors • Return to the H pad\n" + ("Mission paused. Select Start / Continue to resume." if paused else "")

func _on_start() -> void:
	if game_over:
		if won and level_index < 2:
			reset_level(level_index + 1)
		else:
			reset_level(level_index)
	else:
		screen = "play"
		paused = false
	menu_panel.visible = false

func _on_help() -> void:
	menu_label.text = "CONTROLS & HELP"
	status_label.text = "W/S: forward/back • A/D: turn • E or Up Arrow: ascend • Q or Down Arrow: descend\nSpace or left click: rescue / unload group • ←/→: change wind\nV or right click: camera • N: night • P: pause • R: retry\nRescue every marked survivor and return to the H landing pad.\nCompensate for gusting monsoon winds; avoid buildings, trees and rising floodwater."
