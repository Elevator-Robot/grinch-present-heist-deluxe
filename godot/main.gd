extends Node2D

var outdoor_extras_enabled = true
const ART = "res://christmas-village-asset-pack/"
var tex = {}
var player = Vector2(480, 500)
var room = -1
var area = 0
var bedroom_messed = [[false, false], [false, false], [false, false]]
var bed_messed = [[false, false], [false, false], [false, false]]
var kid_dresser_messed = [false, false, false]
var lives = 3
var max_lives = 3
var score = 0
var cleared = [false, false, false]
var gifts = []
var guards = []
var state = "intro"
var offered = []
var speed_bonus = 1.0
var stealth = 1.0
var cooldown = 1.0
var dash_bonus = 1.0
var reach = 29.0
var dash_time = 0.0
var dash_cd = 0.0
var inv = 0.0
var last_dir = Vector2.UP
var clock = 0.0
var message = ""
var message_time = 0.0
var escape_time = 0.0
var particles = []
var choice_delay = 0.0
var choice_cursor = 0
var choice_hover = -1
var choice_selected = -1
var choice_anim = 0.0
var choice_clock = 0.0
var snowman_down = false
var bench_flipped = false
var lamps_down = [false, false]
var table_flipped = [false, false, false]
var couch_messed = [false, false, false]
var tree_messed = [false, false, false]
var pines_shaken = [false, false]
var car_pos = Vector2(320, 520)
var car_angle = 0.0
var car_driving = false
var boat_pos = Vector2(630, 540)
var boat_angle = 0.0
var boat_riding = false
const HOUSE_X = [200, 480, 760]
const HOUSE_NAMES = ["Joy House", "Candy House", "Star House"]
const SLOTS = [Vector2(80, 280), Vector2(125, 280), Vector2(170, 280)]
const CHASE_THRESHOLD = 0.6
# The 3D sight check uses the same floor footprints as movement.
var living_room_solids: Array[Rect2] = [
	Rect2(360, 295, 240, 50).grow(8), Rect2(85, 380, 120, 30).grow(8), Rect2(106, 235, 40, 30).grow(10)
]
var bedroom_solids: Array[Rect2] = [Rect2(98, 210, 190, 140).grow(8), Rect2(730, 230, 140, 75).grow(8)]
const ROUTES = [[Vector2(250,200), Vector2(650,200), Vector2(800,375), Vector2(620,455), Vector2(250,455)], [Vector2(280,180), Vector2(700,180), Vector2(700,450), Vector2(280,450)], [Vector2(230,190), Vector2(300,190), Vector2(300,450), Vector2(650,450), Vector2(800,350), Vector2(800,190)]]
const PERKS = ["Quick Boots", "Soft Steps", "Warm Heart", "Snow Spring", "Long Leap", "Light Fingers"]
const DESCS = ["Move 18% faster", "Sneaking shrinks alert range", "Gain a heart and raise the maximum", "Dash recharges 28% faster", "Dash travels farther", "Pick up presents from farther away"]
func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	randomize()
	for n in ["character", "house1", "house2", "small-tree", "main-tree", "snow-tilemap", "floor-tile", "wall-tileset", "present1", "present2", "present3", "present4", "couch", "table", "rug", "lamp-post", "snowman1", "bench"]:
		tex[n] = load(ART + n + ".png")
	reset_run()
	state = "intro"
func reset_run():
	bed_messed = [[false, false], [false, false], [false, false]]; kid_dresser_messed = [false, false, false]
	choice_cursor = 0; choice_hover = -1; choice_selected = -1; choice_anim = 0.0; choice_clock = 0.0
	player = Vector2(480, 500); room = -1; area = 0; bedroom_messed = [[false, false], [false, false], [false, false]]; lives = 3; max_lives = 3; score = 0
	cleared = [false, false, false]; speed_bonus = 1.0; stealth = 1.0; cooldown = 1.0; dash_bonus = 1.0; reach = 29.0
	dash_time = 0.0; dash_cd = 0.0; inv = 0.0; last_dir = Vector2.UP; clock = 0.0
	gifts.clear(); guards.clear(); particles.clear(); escape_time = 0.0; choice_delay = 0.0; snowman_down = false; bench_flipped = false; lamps_down = [false, false]; table_flipped = [false, false, false]; couch_messed = [false, false, false]; tree_messed = [false, false, false]; pines_shaken = [false, false]; car_pos = Vector2(320, 520); car_angle = 0.0; car_driving = false; boat_pos = Vector2(630, 540); boat_angle = 0.0; boat_riding = false
	for r in range(3):
		var slots = SLOTS.duplicate()
		slots.shuffle()
		for i in range(3):
			gifts.append({"room": r, "pos": slots[i], "taken": false, "kind": i + 1})
	var village_path = [Vector2(130,400), Vector2(830,400), Vector2(830,470), Vector2(130,470)]
	if randf() < 0.5:
		village_path = [Vector2(150,480), Vector2(810,480), Vector2(810,390), Vector2(150,390)]
	guards.append(make_guard(-1, village_path, 62.0 + randf() * 12.0))
	for r in range(3):
		var path = ROUTES[randi() % ROUTES.size()].duplicate()
		if randf() < 0.5:
			path.reverse()
		guards.append(make_guard(r, path, 65.0 + randf() * 15.0))
		for a in range(1, 3):
			var family = make_guard(r, [Vector2(360, 180), Vector2(620, 180), Vector2(620, 470), Vector2(360, 470)], 55.0 + randf() * 8.0)
			family.area = a; family.home_area = a; family.role = a; guards.append(family)
	state = "playing"; say("Find gifts. Clear a house for a trick.")
func make_guard(r, path, base):
	return {"room": r, "area": 0, "home_area": 0, "role": 0, "pos": path[0], "path": path, "index": 1, "angle": 0.0, "base": base, "alert": 0.0, "home": r, "chasing": false, "listen": 0.0, "noise": Vector2.ZERO, "walk": PackedVector2Array(), "walk_index": 0, "idle": 0.0, "focus": path[0], "site": -1}
func poof(at):
	var colors = [Color("#ffe276"), Color("#ff6f91"), Color("#78dff5"), Color("#a5f29e"), Color("#ffffff")]
	for i in range(16):
		var direction = Vector2.from_angle(TAU * i / 16.0 + randf_range(-0.15, 0.15))
		particles.append({"pos": at, "vel": direction * randf_range(50.0, 100.0) + Vector2(0, -25), "life": 0.7, "room": room, "area": area, "color": colors[i % colors.size()]})
	Input.start_joy_vibration(0, 0.3, 0.65, 0.15)
func say(s):
	message = s; message_time = 3.0
func reward_card_at(pos: Vector2) -> int:
	for i in range(3):
		if Rect2(127.0 + i * 240.0, 150.0, 210.0, 300.0).has_point(pos):
			return i
	return -1
func begin_card(i: int):
	if choice_selected < 0 and i >= 0 and i < offered.size():
		choice_cursor = i; choice_selected = i; choice_anim = 0.34
		Input.start_joy_vibration(0, 0.2, 0.4, 0.12)
func _input(event):
	if state == "choice" and choice_selected < 0:
		if event is InputEventMouseMotion:
			choice_hover = reward_card_at(get_local_mouse_position())
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var hit = reward_card_at(get_local_mouse_position())
			if hit >= 0:
				begin_card(hit)
			return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE or event.keycode == KEY_F11:
		var mode = DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
		
	if event.keycode == KEY_R:
		reset_run(); return
	if state == "intro" or state == "won" or state == "lost":
		if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			reset_run()
		return
	if state == "reveal":
		if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			state = "choice"
		return
	if state == "choice":
		if choice_selected >= 0:
			return
		if event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT:
			choice_hover = -1
			choice_cursor = posmod(choice_cursor + (-1 if event.keycode == KEY_LEFT else 1), 3)
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			begin_card(choice_cursor)
		elif event.keycode >= KEY_1 and event.keycode <= KEY_3:
			begin_card(int(event.keycode - KEY_1))
		return
	if event.keycode == KEY_B:
		toggle_boat(); return
	if event.keycode == KEY_C:
		toggle_car(); return
	if event.keycode == KEY_F:
		topple_snowman(); return
	if event.keycode == KEY_E:
		interact()
	if event.keycode == KEY_SPACE and dash_cd <= 0.0 and not car_driving and not boat_riding:
		var dash_input = Vector2(int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)), int(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)))
		if dash_input.length_squared() > 0.0:
			last_dir = dash_input.normalized()
		dash_time = 0.22 * dash_bonus; dash_cd = maxf(1.25, 3.5 * cooldown)
func select_perk(i):
	if i >= offered.size():
		return
	var p = offered[i]
	match p:
		0: speed_bonus = 1.18
		1: stealth = 0.72
		2: max_lives += 1; lives += 1
		3: cooldown = 0.72
		4: dash_bonus = 1.3
		5: reach += 10.0
	state = "playing"; inv = maxf(inv, 1.0); say(PERKS[p] + " acquired!")
func reset_chase():
	escape_time = 0.0
	for g in guards:
		g.room = g.home; g.area = g.home_area; g.pos = g.path[0]; g.index = 1; g.alert = 0.0; g.chasing = false; g.listen = 0.0; g.walk = PackedVector2Array(); g.idle = 0.0; g.site = -1
func move_chasers(next_room, doorway, next_area = 0):
	var pursuit_arrived = false
	for g in guards:
		if g.room == room and g.area == area and g.chasing:
			g.room = next_room; g.area = next_area; g.pos = doorway
			pursuit_arrived = true
	if pursuit_arrived:
		for g in guards:
			if g.room == next_room and g.area == next_area:
				g.chasing = true; g.listen = 0.0; g.alert = 0.0
func toggle_car():
	if not outdoor_extras_enabled or room >= 0 or boat_riding:
		return
	if car_driving:
		car_driving = false
		player = car_pos + Vector2(0, 42 if car_pos.y < 350 else -42)
		player.y = clamp(player.y, 300.0, 565.0)
		say("Parked!")
	elif player.distance_to(car_pos) < 65.0:
		car_driving = true; player = car_pos; dash_time = 0.0; say("Take it for a spin!")
func toggle_boat():
	if not outdoor_extras_enabled or room >= 0 or car_driving:
		return
	if boat_riding:
		if boat_pos.x > 650.0:
			say("Return to the dock to get out."); return
		boat_riding = false; boat_pos = Vector2(630, 540); boat_angle = 0.0
		player = Vector2(578, 540); say("Back on shore!")
	elif player.distance_to(Vector2(578, 540)) < 48.0:
		boat_riding = true; dash_time = 0.0; player = boat_pos; say("Boat ride! Return to the dock to get out.")
func mischief_noise(at: Vector2):
	var heard = false
	for g in guards:
		if g.room == room and g.area == area and not g.chasing and g.pos.distance_to(at) <= 220.0:
			g.listen = 1.4; g.noise = at; heard = true
	if heard:
		say("Someone heard that!")

func topple_snowman():
	if room >= 0:
		if area > 0:
			if not bed_messed[room][area - 1] and Rect2(35, 140, 300, 270).has_point(player):
				bed_messed[room][area - 1] = true; poof(Vector2(180, 290)); mischief_noise(Vector2(180, 290)); say("Bed unmade!"); return
			var prop = Vector2(700, 420) if area == 1 else Vector2(800, 245)
			if not bedroom_messed[room][area - 1] and player.distance_to(prop) < 100.0:
				bedroom_messed[room][area - 1] = true; poof(prop); mischief_noise(prop); say("Toys everywhere!" if area == 1 else "Drawers scrambled!")
			elif area == 1 and not kid_dresser_messed[room] and player.distance_to(Vector2(800, 245)) < 100.0:
				kid_dresser_messed[room] = true; poof(Vector2(800, 245)); mischief_noise(Vector2(800, 245)); say("Drawers scrambled!")
			return
		if not tree_messed[room] and Rect2(20, 65, 235, 245).has_point(player):
			tree_messed[room] = true; poof(Vector2(130, 255)); say("Ornaments everywhere!"); mischief_noise(Vector2(130, 255))
		elif not table_flipped[room] and Rect2(50, 305, 190, 140).has_point(player):
			table_flipped[room] = true
			poof(Vector2(145, 375))
			say("Table flipped!"); mischief_noise(Vector2(145, 375))
		elif not couch_messed[room] and Rect2(335, 240, 290, 150).has_point(player):
			couch_messed[room] = true
			poof(Vector2(480, 310))
			Input.start_joy_vibration(0, 0.3, 0.65, 0.16)
			say("Couch cushions scattered!"); mischief_noise(Vector2(480, 310))
		return
	if not car_driving and not boat_riding:
		for i in range(2):
			var pine_pos = Vector2([65.0, 895.0][i], 300)
			if not pines_shaken[i] and player.distance_to(pine_pos) < 65.0:
				pines_shaken[i] = true
				for j in range(12):
					var a = TAU * j / 12.0
					particles.append({"pos": pine_pos, "vel": Vector2.from_angle(a) * randf_range(40.0, 100.0), "life": 0.6, "room": -1, "color": Color("#88bd66")})
				Input.start_joy_vibration(0, 0.35, 0.6, 0.16); say("Pine needles everywhere!"); mischief_noise(pine_pos); return
		for i in range(2):
			var lamp_pos = Vector2([89.0, 871.0][i], 383)
			if not lamps_down[i] and player.distance_to(lamp_pos) < 55.0:
				lamps_down[i] = true
				for j in range(12):
					var a = TAU * j / 12.0
					particles.append({"pos": lamp_pos, "vel": Vector2.from_angle(a) * randf_range(40.0, 100.0), "life": 0.55, "room": -1, "color": Color("#ffd56a")})
				Input.start_joy_vibration(0, 0.35, 0.7, 0.18)
				say("Lamp toppled!"); mischief_noise(lamp_pos); return
	if outdoor_extras_enabled and not car_driving and not boat_riding and not bench_flipped and Rect2(420, 500, 110, 70).has_point(player):
		bench_flipped = true; poof(Vector2(480, 544)); Input.start_joy_vibration(0, 0.35, 0.6, 0.16); say("Bench flipped!"); mischief_noise(Vector2(480, 544)); return
	if room >= 0 or car_driving or boat_riding or snowman_down or player.distance_to(Vector2(849, 510)) > 65.0:
		return
	snowman_down = true
	for i in range(12):
		var direction = Vector2.from_angle(TAU * i / 12.0)
		particles.append({"pos": Vector2(849, 510), "vel": direction * randf_range(40.0, 90.0) + Vector2(0, -35), "life": 0.6, "room": -1, "color": Color("#eefaff")})
	Input.start_joy_vibration(0, 0.45, 0.8, 0.2)
	say("Snowman: disassembled!"); mischief_noise(Vector2(849, 510))

# The 3D village extends past the edges of the original screen.
func at_escape():
	return player.x > 850.0 and player.y > 500.0

func outdoor_bounds() -> Rect2:
	return Rect2(20, 215, 920, 350)

func interact():
	if car_driving or boat_riding:
		say("Park and get out first."); return
	if room < 0:
		for i in range(3):
			if player.distance_to(Vector2(HOUSE_X[i], 305)) < 65.0:
				move_chasers(i, Vector2(480, 575)); room = i; player = Vector2(480, 520); inv = 1.0; say("Search the house. Hold Shift to sneak."); return
		if at_escape():
			if score >= 3:
				state = "won"
			else:
				say("Collect at least 3 presents to escape.")
	elif area == 0 and (player.distance_to(Vector2(360, 110)) < 65.0 or player.distance_to(Vector2(720, 110)) < 65.0):
		var destination = 1 if player.x < 540.0 else 2
		move_chasers(room, Vector2(480, 575), destination); area = destination; player = Vector2(480, 520); inv = 1.0; say("Search the bedroom.")
	elif area > 0 and player.y > 490.0 and abs(player.x - 480.0) < 75.0:
		var door_x = 360.0 if area == 1 else 720.0
		move_chasers(room, Vector2(door_x, 110), 0); area = 0; player = Vector2(door_x, 170); inv = 1.0; say("Back in the living room.")
	elif area == 0 and player.y > 490.0 and abs(player.x - 480.0) < 75.0:
		move_chasers(-1, Vector2(HOUSE_X[room], 315)); player = Vector2(HOUSE_X[room], 355); room = -1; inv = 1.0; say("Back in the village.")
func blocked(p, is_guard = false):
	if room < 0:
		if p.y < 300.0 and p.x > 115.0 and p.x < 845.0:
			return true
		for x in [65.0, 895.0]:
			if Rect2(x - 10.0, 286.0, 20.0, 24.0).grow(8.0).has_point(p):
				return true
		for i in range(2):
			if not lamps_down[i] and Rect2([89.0, 871.0][i] - 7.0, 378.0, 14.0, 20.0).grow(6.0).has_point(p):
				return true
		if outdoor_extras_enabled and Rect2(430, 535, 100, 25).grow(5.0).has_point(p):
			return true
		if not snowman_down and Rect2(835, 520, 28, 20).grow(6.0).has_point(p):
			return true
		if outdoor_extras_enabled and not car_driving and Rect2(car_pos - Vector2(30, 14), Vector2(60, 28)).grow(6.0).has_point(p):
			return true
		if outdoor_extras_enabled and Rect2(600, 505, 200, 95).has_point(p) and (not boat_riding or is_guard):
			return true
		if car_driving and not is_guard:
			return Rect2(405, 495, 150, 90).has_point(p) or Rect2(790, 450, 100, 100).has_point(p) or Rect2(55, 360, 70, 70).has_point(p) or Rect2(835, 360, 70, 70).has_point(p)
		return false
	for solid in indoor_solids():
		if solid.has_point(p):
			return true
	return false

func indoor_solids() -> Array[Rect2]:
	return bedroom_solids if area > 0 else living_room_solids

func sight_range(sneaking: bool) -> float:
	return 75.0 * stealth if sneaking else 145.0

func has_clear_sight(_origin: Vector2, _target: Vector2) -> bool:
	# The original 2D patrols only check distance and facing.
	return true

func activity_sites():
	if room < 0:
		return [[Vector2(192, 360), Vector2(200, 300)], [Vector2(480, 360), Vector2(480, 300)], [Vector2(768, 360), Vector2(760, 300)], [Vector2(390, 480), Vector2(480, 550)], [Vector2(560, 456), Vector2(700, 520)], [Vector2(150, 456), Vector2(90, 380)], [Vector2(840, 480), Vector2(850, 540)]]
	if area == 0:
		return [[Vector2(216, 240), Vector2(125, 235)], [Vector2(240, 432), Vector2(145, 375)], [Vector2(480, 390), Vector2(480, 305)], [Vector2(700, 200), Vector2(700, 105)], [Vector2(760, 460), Vector2(820, 410)]]
	if area == 1:
		return [[Vector2(320, 390), Vector2(190, 280)], [Vector2(700, 360), Vector2(800, 250)], [Vector2(630, 480), Vector2(680, 420)], [Vector2(480, 180), Vector2(480, 100)]]
	return [[Vector2(320, 390), Vector2(190, 280)], [Vector2(700, 360), Vector2(800, 250)], [Vector2(480, 180), Vector2(480, 100)], [Vector2(520, 480), Vector2(480, 400)]]
func free_activity_cell(grid, pos):
	var best = Vector2i(-1, -1)
	var best_dist = INF
	for y in range(5, 24):
		for x in range(2, 39):
			var cell = Vector2i(x, y)
			if grid.is_point_solid(cell):
				continue
			var d = (Vector2(x * 24, y * 24) - pos).length_squared()
			if d < best_dist:
				best = cell
				best_dist = d
	return best
func plan_activity(g):
	var grid = AStarGrid2D.new()
	grid.region = Rect2i(2, 5, 37, 19)
	grid.cell_size = Vector2(24, 24)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(5, 24):
		for x in range(2, 39):
			var p = Vector2(x * 24, y * 24)
			var solid = p.y < (312.0 if room < 0 else 126.0) or p.y > 552.0
			if not solid:
				for o in [Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
					if blocked(p + o, true):
						solid = true
						break
			grid.set_point_solid(Vector2i(x, y), solid)
	var start = free_activity_cell(grid, g.pos)
	if start.x < 0:
		g.idle = 0.8
		return
	var sites = activity_sites()
	var picks = range(sites.size())
	picks.shuffle()
	for i in picks:
		if i == g.site:
			continue
		var goal = free_activity_cell(grid, sites[i][0])
		if goal.x < 0 or goal == start:
			continue
		var path = grid.get_point_path(start, goal)
		if path.size() < 2:
			continue
		g.walk = path
		g.walk_index = 0
		g.focus = sites[i][1]
		g.site = i
		return
	g.idle = 0.8
func activity_step(g, delta, heat):
	if g.idle > 0.0:
		g.idle = maxf(0.0, g.idle - delta)
		var look: Vector2 = g.focus - g.pos
		if look.length_squared() > 1.0:
			g.angle = look.angle()
		return
	if g.walk.is_empty():
		plan_activity(g)
		return
	var target: Vector2 = g.walk[g.walk_index]
	var step: Vector2 = target - g.pos
	var distance = step.length()
	var travel = minf(distance, g.base * (1.0 + heat * 0.1) * delta)
	if distance > 0.01:
		var next: Vector2 = g.pos + step.normalized() * travel
		if blocked(next, true) and not blocked(g.pos, true):
			g.walk = PackedVector2Array()
			return
		g.angle = step.angle()
		g.pos = next
	if distance <= travel + 0.01:
		g.walk_index += 1
		if g.walk_index >= g.walk.size():
			g.walk = PackedVector2Array()
			g.idle = randf_range(1.2, 3.2)
			var look: Vector2 = g.focus - g.pos
			if look.length_squared() > 1.0:
				g.angle = look.angle()

func caught():
	if inv > 0.0:
		return
	car_driving = false; boat_riding = false; boat_pos = Vector2(630, 540); boat_angle = 0.0
	lives -= 1; inv = 2.4; dash_time = 0.0; room = -1; area = 0; player = Vector2(480, 500)
	reset_chase()
	Input.start_joy_vibration(0, 0.8, 1.0, 0.3)
	say("Caught! Back in the village.")
	if lives <= 0:
		state = "lost"
func _process(delta):
	choice_clock += delta
	if state == "choice" and choice_selected >= 0:
		choice_anim -= delta
		if choice_anim <= 0.0:
			select_perk(choice_selected); return
	for particle in particles:
		particle.life -= delta
		particle.pos += particle.vel * delta
		particle.vel += Vector2(0, 80 * delta)
	particles = particles.filter(func(p): return p.life > 0.0)
	if state == "reveal":
		choice_delay -= delta
		if choice_delay <= 0.0:
			state = "choice"
	if state != "playing":
		queue_redraw(); return
	clock += delta; inv = maxf(0.0, inv - delta); message_time = maxf(0.0, message_time - delta); dash_cd = maxf(0.0, dash_cd - delta)
	var dx = int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	var dy = int(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W))
	var dir = Vector2(dx, dy).normalized()
	var sneaking = Input.is_key_pressed(KEY_SHIFT)
	var speed = 255.0 if car_driving else (115.0 if boat_riding else (92.0 if sneaking else 165.0) * speed_bonus)
	if dash_time > 0.0:
		dir = last_dir; speed = 340.0 * speed_bonus; dash_time = maxf(0.0, dash_time - delta)
	elif dir.length() > 0.0:
		last_dir = dir
	var bounds = outdoor_bounds() if room < 0 else Rect2(42, 90, 876, 465)
	var next_x = clampf(player.x + dir.x * speed * delta, bounds.position.x, bounds.end.x)
	var next_y = clampf(player.y + dir.y * speed * delta, bounds.position.y, bounds.end.y)
	if not blocked(Vector2(next_x, player.y)):
		player.x = next_x
	if not blocked(Vector2(player.x, next_y)):
		player.y = next_y
	if car_driving:
		player.y = max(player.y, 335.0)
		car_pos = player
		if dir.length() > 0.0:
			car_angle = dir.angle()
	if boat_riding:
		player.x = clamp(player.x, 625.0, 775.0); player.y = clamp(player.y, 525.0, 565.0)
		boat_pos = player
		if dir.length() > 0.0:
			boat_angle = dir.angle()
	for gift in gifts:
		if area == 0 and gift.room == room and not gift.taken and player.distance_to(gift.pos) < reach:
			gift.taken = true; poof(gift.pos); score += 1; say("Present found! %d / 9" % score)
			var all_taken = true
			for other in gifts:
				if other.room == room and not other.taken:
					all_taken = false
			if all_taken and not cleared[room]:
				cleared[room] = true; offered = [0, 1, 2, 3, 4, 5]; offered.shuffle(); choice_delay = 1.05; choice_cursor = 0; choice_hover = -1; choice_selected = -1; choice_anim = 0.0; choice_clock = 0.0; state = "reveal"
				queue_redraw(); return
	var heat = cleared.count(true)
	var nearest = INF
	var anyone = false
	for g in guards:
		if g.room != room or g.area != area:
			continue
		if g.chasing:
			anyone = true
			var step = player - g.pos
			nearest = minf(nearest, step.length())
			if step.length() < 24.0 and inv <= 0.0:
				caught(); queue_redraw(); return
			if step.length() > 0.01:
				g.angle = step.angle()
				var velocity = step.normalized() * (175.0 + heat * 9.0) * delta
				var options = [velocity, Vector2(velocity.x, 0), Vector2(0, velocity.y), Vector2(-velocity.y, velocity.x), Vector2(velocity.y, -velocity.x)]
				for v in options:
					if v.length_squared() > 0.0001 and (blocked(g.pos, true) or not blocked(g.pos + v, true)):
						g.pos += v; break
			continue
		if g.alert > 0.0:
			g.listen = 0.0
		elif g.listen > 0.0:
			g.listen = maxf(0.0, g.listen - delta)
			var toward: Vector2 = g.noise - g.pos
			if toward.length_squared() > 1.0:
				g.angle = toward.angle()
		else:
			activity_step(g, delta, heat)
		var to_player: Vector2 = player - g.pos
		var alert_range := sight_range(sneaking)
		var angle_delta = absf(wrapf(to_player.angle() - g.angle, -PI, PI))
		var tracking = g.alert > 0.0 and to_player.length() < alert_range
		var in_view = angle_delta < 0.48 and to_player.dot(Vector2.from_angle(g.angle)) < alert_range * cos(0.48) / cos(angle_delta)
		var seen = inv <= 0.0 and (tracking or in_view) and has_clear_sight(g.pos, player)
		if seen and to_player.length_squared() > 1.0:
			g.angle = to_player.angle()
			g.listen = 0.0
		g.alert = 1.0 if inv <= 0.0 and to_player.length() < 24.0 else clampf(g.alert + (delta if seen else -delta * 1.5), 0.0, 1.0)
		if g.alert > CHASE_THRESHOLD and inv <= 0.0:
			for other in guards:
				if other.room == room and other.area == area:
					other.chasing = true; other.listen = 0.0
			Input.start_joy_vibration(0, 0.6, 0.9, 0.2)
			say("Spotted! Run!")
	if anyone and nearest > 320.0:
		escape_time += delta
		if escape_time > 2.0:
			reset_chase(); say("You lost them!")
	else:
		escape_time = 0.0
	queue_redraw()
func art(name, rect, tint = Color.WHITE):
	if tex.has(name) and tex[name] != null:
		draw_texture_rect(tex[name], rect, false, tint)
func label_at(pos, words, size = 20, color = Color.WHITE):
	draw_string(ThemeDB.fallback_font, pos, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
func prompt():
	if room < 0:
		if boat_riding:
			return "B GET OUT" if boat_pos.x <= 650.0 else "RETURN TO THE DOCK"
		if outdoor_extras_enabled and not car_driving and player.distance_to(Vector2(578, 540)) < 48.0:
			return "B BOAT RIDE"
		if car_driving:
			return "C GET OUT"
		if outdoor_extras_enabled and player.distance_to(car_pos) < 65.0:
			return "C DRIVE CAR"
		for i in range(2):
			if not pines_shaken[i] and player.distance_to(Vector2([65.0, 895.0][i], 300)) < 65.0:
				return "F SHAKE PINE"
		for i in range(2):
			if not lamps_down[i] and player.distance_to(Vector2([89.0, 871.0][i], 383)) < 55.0:
				return "F TOPPLE LAMP"
		if outdoor_extras_enabled and not bench_flipped and Rect2(420, 500, 110, 70).has_point(player):
			return "F FLIP BENCH"
		if not snowman_down and player.distance_to(Vector2(849, 510)) < 65.0:
			return "F TOPPLE SNOWMAN  |  E ESCAPE" if at_escape() else "F TOPPLE SNOWMAN"
		for i in range(3):
			if player.distance_to(Vector2(HOUSE_X[i], 305)) < 65.0:
				return "E  SNEAK INSIDE"
		if at_escape():
			return "E  ESCAPE" if score >= 3 else "NEED 3 PRESENTS"
	elif area > 0:
		if player.y > 490.0 and abs(player.x - 480.0) < 75.0:
			return "E  BACK TO LIVING ROOM"
		if not bed_messed[room][area - 1] and Rect2(35, 140, 300, 270).has_point(player):
			return "F  MESS UP BED"
		var prop = Vector2(700, 420) if area == 1 else Vector2(800, 245)
		if not bedroom_messed[room][area - 1] and player.distance_to(prop) < 100.0:
			return "F  SCATTER TOYS" if area == 1 else "F  RUMMAGE DRESSER"
		if area == 1 and not kid_dresser_messed[room] and player.distance_to(Vector2(800, 245)) < 100.0:
			return "F  RUMMAGE DRESSER"
	elif player.distance_to(Vector2(360, 110)) < 65.0 or player.distance_to(Vector2(720, 110)) < 65.0:
		return "E  KIDS ROOM" if player.x < 540.0 else "E  MASTER BEDROOM"
	elif not tree_messed[room] and Rect2(20, 65, 235, 245).has_point(player):
		return "F TRASH TREE"
	elif not table_flipped[room] and Rect2(50, 305, 190, 140).has_point(player):
		return "F FLIP TABLE"
	elif not couch_messed[room] and Rect2(335, 240, 290, 150).has_point(player):
		return "F  TRASH COUCH"
	elif player.y > 490.0 and abs(player.x - 480.0) < 75.0:
		return "E  BACK TO VILLAGE"
	return ""
func draw_pond():
	draw_rect(Rect2(596, 501, 208, 99), Color("#325b71"))
	draw_rect(Rect2(600, 505, 200, 95), Color("#398fa8"))
	draw_rect(Rect2(604, 509, 192, 91), Color("#53b8c9"))
	for i in range(4):
		draw_line(Vector2(660 + i * 32, 520 + (i % 2) * 24), Vector2(678 + i * 32, 520 + (i % 2) * 24), Color("#b8edf0"), 3.0)
	draw_rect(Rect2(567, 525, 61, 26), Color("#694b41"))
	draw_rect(Rect2(570, 528, 55, 20), Color("#c6905d"))
	for x in range(575, 625, 10):
		draw_line(Vector2(x, 528), Vector2(x, 548), Color("#8d614a"), 2.0)
func draw_boat():
	draw_set_transform(boat_pos, boat_angle)
	draw_colored_polygon(PackedVector2Array([Vector2(-28, -14), Vector2(25, -14), Vector2(32, 0), Vector2(25, 14), Vector2(-28, 14), Vector2(-33, 0)]), Color("#5b3c3c"))
	draw_colored_polygon(PackedVector2Array([Vector2(-24, -10), Vector2(22, -10), Vector2(27, 0), Vector2(22, 10), Vector2(-24, 10), Vector2(-28, 0)]), Color("#dd8c52"))
	draw_rect(Rect2(-10, -10, 5, 20), Color("#ffe0a3"))
	if boat_riding:
		draw_circle(Vector2(3, 0), 7, Color("#69bb65"))
		draw_circle(Vector2(5, -2), 2, Color("#1a3d3b"))
	draw_set_transform(Vector2.ZERO)
func draw_car():
	draw_set_transform(car_pos, car_angle)
	draw_rect(Rect2(-30, -21, 16, 7), Color("#192535"))
	draw_rect(Rect2(14, -21, 16, 7), Color("#192535"))
	draw_rect(Rect2(-30, 14, 16, 7), Color("#192535"))
	draw_rect(Rect2(14, 14, 16, 7), Color("#192535"))
	draw_rect(Rect2(-33, -16, 66, 32), Color("#482b38"))
	draw_rect(Rect2(-30, -13, 60, 26), Color("#df5963"))
	draw_rect(Rect2(-12, -11, 25, 22), Color("#ffe4a4"))
	draw_rect(Rect2(-9, -9, 19, 18), Color("#6bc9d8"))
	draw_rect(Rect2(25, -9, 5, 5), Color("#fff1a8"))
	draw_rect(Rect2(25, 4, 5, 5), Color("#fff1a8"))
	draw_set_transform(Vector2.ZERO)
func ground_ellipse(pos: Vector2, radius: float, flatten: float, color: Color):
	draw_set_transform(pos, 0.0, Vector2(1.0, flatten))
	draw_circle(Vector2.ZERO, radius, color)
	draw_set_transform(Vector2.ZERO, 0.0)
func draw_guard(g):
	if g.room != room or g.area != area:
		return
	if not g.chasing and g.alert > 0.0:
		var wheel = g.pos + Vector2(0, -42)
		var warning: float = clampf(g.alert / 0.6, 0.0, 1.0)
		draw_circle(wheel, 10.0, Color(0.05, 0.08, 0.13, 0.9))
		draw_arc(wheel, 7.0, -PI / 2.0, -PI / 2.0 + TAU * warning, 24, Color(1.0, 0.78 - warning * 0.45, 0.15, 1.0), 3.0)
	if g.listen > 0.0 and not g.chasing:
		draw_arc(g.pos, 28.0, 0.0, TAU, 32, Color(0.43, 0.9, 0.82, 0.7), 2.0)
	var direction = Vector2.from_angle(g.angle)
	var patrol_base = 0
	if absf(direction.x) > absf(direction.y):
		patrol_base = 8 if direction.x < 0 else 12
	elif direction.y < 0:
		patrol_base = 4
	var patrol_frame = patrol_base + (0 if (g.listen > 0.0 or g.alert > 0.0 or g.idle > 0.0) and not g.chasing else int(clock * (8.0 if g.chasing else 5.0)) % 4)
	var size = 36.0 if g.role == 1 else 48.0
	var family_color = Color("#8ce7ff") if g.role == 1 else (Color("#e4b0f2") if g.role == 2 else Color(1.0, 0.5, 0.5))
	draw_texture_rect_region(tex["character"], Rect2(g.pos - Vector2(size / 2.0, size * 2.0 / 3.0), Vector2(size, size)), Rect2(patrol_frame * 16, 0, 16, 16), family_color)
func draw_player():
	var base = 0
	if absf(last_dir.x) > absf(last_dir.y):
		base = 8 if last_dir.x < 0 else 12
	elif last_dir.y < 0:
		base = 4
	var frame = base + int(clock * 5.0) % 4
	var alpha = 0.5 if inv > 0.0 and int(clock * 10.0) % 2 == 0 else 1.0
	if not car_driving and not boat_riding:
		draw_texture_rect_region(tex["character"], Rect2(player - Vector2(24, 32), Vector2(48, 48)), Rect2(frame * 16, 0, 16, 16), Color(0.72, 1.0, 0.72, alpha))
func draw_house_tree():
	var rectangles = [Rect2(70, 105, 110, 160), Rect2(65, 95, 125, 170), Rect2(55, 105, 145, 160)]
	var tints = [Color("#c7f8d5"), Color.WHITE, Color("#a7e1cb")]
	var tint: Color = tints[room]
	art("main-tree", rectangles[room], tint.darkened(0.3) if tree_messed[room] else tint)
	if not tree_messed[room]:
		var palettes = [[Color("#ff6388"), Color("#ffdb72")], [Color("#70e7fa"), Color("#ffdf82")], [Color("#f6a7e0"), Color("#fff2a1")]]
		for i in range(16):
			var row: int = floori(float(i) / 4.0)
			var yy: float = 132.0 + row * 27.0
			var xx: float = 125.0 + (float(i % 4) - 1.5) * (12.0 + row * 6.0)
			var glow: Color = palettes[room][i % 2]
			glow.a = 0.65 + 0.35 * (0.5 + 0.5 * sin(clock * 4.0 + i * 1.7))
			draw_circle(Vector2(xx, yy), 3.8, glow)
			draw_circle(Vector2(xx - 1, yy - 1), 1.0, Color.WHITE)
		draw_colored_polygon(PackedVector2Array([Vector2(125, 96), Vector2(128, 103), Vector2(135, 104), Vector2(130, 109), Vector2(132, 116), Vector2(125, 112), Vector2(118, 116), Vector2(120, 109), Vector2(115, 104), Vector2(122, 103)]), Color("#ffe38a"))
	else:
		for spot in [Vector2(56, 280), Vector2(98, 296), Vector2(150, 304), Vector2(206, 291), Vector2(224, 267)]:
			draw_circle(spot, 5.0, Color("#ff9569"))
func draw_room_doors():
	for i in range(2):
		var x = 360.0 if i == 0 else 720.0
		var c = Color("#68d9e8") if i == 0 else Color("#d3a3eb")
		draw_rect(Rect2(x - 38, 28, 76, 98), Color("#211827"))
		draw_rect(Rect2(x - 30, 36, 60, 87), Color("#795344"))
		draw_rect(Rect2(x - 23, 44, 46, 53), c.darkened(0.5))
		draw_circle(Vector2(x, 70), 8.0, c)
		draw_circle(Vector2(x + 20, 105), 3.0, Color("#ffe284"))
func draw_bedroom():
	var kid = area == 1
	var accent = Color("#61d9e8") if kid else Color("#d3a0e8")
	draw_rect(Rect2(0, 0, 960, 600), Color("#765b46"))
	for x in range(0, 960, 32):
		for y in range(90, 600, 32):
			draw_texture_rect_region(tex["floor-tile"], Rect2(x, y, 32, 32), Rect2(0, 0, 16, 16))
	draw_rect(Rect2(0, 0, 960, 102), Color("#273b53") if kid else Color("#3c284b"))
	draw_rect(Rect2(0, 102, 960, 12), Color(0.03, 0.04, 0.09, 0.35))
	draw_rect(Rect2(290, 248, 415, 190), Color("#29455a") if kid else Color("#593d5e"))
	draw_rect(Rect2(306, 264, 383, 158), accent.darkened(0.55))
	if kid:
		for i in range(4):
			var pos = Vector2(650 + i * 30, 420 + (i % 2) * 10) if not bedroom_messed[room][0] else Vector2(620 + i * 45, 445 - (i % 2) * 35)
			draw_rect(Rect2(pos, Vector2(22, 22)), [Color("#ff758d"), Color("#ffd56f"), Color("#8ce5f4"), Color("#9cec9d")][i])
	draw_rect(Rect2(430, 535, 100, 65), Color("#8c302d"))
func draw_bed():
	var accent = Color("#61d9e8") if area == 1 else Color("#d3a0e8")
	draw_rect(Rect2(98, 193, 190, 165), Color(0.02, 0.03, 0.05, 0.35))
	draw_rect(Rect2(90, 185, 190, 165), Color("#533d38"))
	draw_rect(Rect2(102, 198, 166, 139), Color("#e9e0d6"))
	draw_rect(Rect2(112, 210, 146, 38), Color("#f7f4e8"))
	draw_rect(Rect2(102, 258, 166, 79), accent.darkened(0.22))
	for x in range(115, 260, 32):
		draw_circle(Vector2(x, 295), 5, accent.lightened(0.4))

	if bed_messed[room][area - 1]:
		draw_colored_polygon(PackedVector2Array([Vector2(105, 268), Vector2(151, 250), Vector2(190, 279), Vector2(245, 255), Vector2(265, 310), Vector2(215, 335), Vector2(165, 317), Vector2(105, 338)]), accent.lightened(0.12))
		draw_line(Vector2(115, 300), Vector2(210, 288), accent.darkened(0.35), 4.0)
		draw_rect(Rect2(71, 343, 45, 22), Color("#f7f4e8"))
		draw_rect(Rect2(229, 218, 37, 28), Color("#f7f4e8"))

func draw_dresser():
	var accent = Color("#61d9e8") if area == 1 else Color("#d3a0e8")
	draw_rect(Rect2(738, 193, 140, 120), Color(0.02, 0.03, 0.05, 0.35))
	draw_rect(Rect2(730, 185, 140, 120), Color("#513b38"))
	for y in range(200, 291, 30):
		draw_rect(Rect2(740, y, 120, 23), Color("#a87952"))
		draw_circle(Vector2(800, y + 11), 3, Color("#ffe18a"))
	if (area == 2 and bedroom_messed[room][1]) or (area == 1 and kid_dresser_messed[room]):
		draw_rect(Rect2(746, 292, 125, 20), Color("#d7915e")); draw_rect(Rect2(708, 330, 35, 15), accent)

func draw_bedroom_entities():
	var items = [{"y":334.0, "kind":"bed"}, {"y":289.0, "kind":"dresser"}, {"y":player.y, "kind":"player"}]
	for g in guards:
		if g.room == room and g.area == area:
			items.append({"y":g.pos.y, "kind":"guard", "guard":g})
	items.sort_custom(func(a, b): return a.y < b.y)
	for item in items:
		match item.kind:
			"bed": draw_bed()
			"dresser": draw_dresser()
			"player": draw_player()
			"guard": draw_guard(item.guard)

func draw_outdoor_pines():
	for i in range(2):
		var pine_x: float = [65.0, 895.0][i]
		if pines_shaken[i]:
			draw_set_transform(Vector2(pine_x, 300), 0.25 if i == 0 else -0.25)
			art("small-tree", Rect2(-35, -145, 70, 145))
			draw_set_transform(Vector2.ZERO, 0.0)
			draw_line(Vector2(pine_x - 20, 315), Vector2(pine_x - 11, 309), Color("#619c58"), 3.0)
			draw_line(Vector2(pine_x + 12, 312), Vector2(pine_x + 23, 319), Color("#619c58"), 3.0)
			draw_line(Vector2(pine_x - 4, 325), Vector2(pine_x + 5, 320), Color("#81bd68"), 3.0)
		else:
			art("small-tree", Rect2(pine_x - 35, 155, 70, 145))
func draw_outdoor_lamps():
	for i in range(2):
		var lamp_x = [89.0, 871.0][i]
		if lamps_down[i]:
			draw_set_transform(Vector2(lamp_x, 398), PI / 2.0 if i == 0 else -PI / 2.0)
			art("lamp-post", Rect2(-24, -90, 48, 90), Color(0.55, 0.55, 0.55))
			draw_set_transform(Vector2.ZERO, 0.0)
		else:
			art("lamp-post", Rect2(lamp_x - 24, 308, 48, 90))
func draw_outdoor_snowman():
	if not snowman_down:
		art("snowman1", Rect2(820, 475, 58, 68))
	else:
		draw_line(Vector2(820, 530), Vector2(797, 517), Color("#583f39"), 4.0)
		draw_line(Vector2(868, 538), Vector2(893, 548), Color("#583f39"), 4.0)
		draw_circle(Vector2(834, 532), 19, Color("#6e8399"))
		draw_circle(Vector2(834, 529), 16, Color("#e9f9ff"))
		draw_circle(Vector2(858, 535), 15, Color("#6e8399"))
		draw_circle(Vector2(858, 532), 12, Color("#ffffff"))
		draw_circle(Vector2(887, 518), 13, Color("#6e8399"))
		draw_circle(Vector2(887, 515), 10, Color("#f8ffff"))
		draw_circle(Vector2(884, 513), 2, Color("#243042"))
		draw_circle(Vector2(891, 513), 2, Color("#243042"))
		draw_rect(Rect2(898, 495, 18, 6), Color("#202634"))
		draw_rect(Rect2(902, 486, 10, 10), Color("#202634"))
func draw_outdoor_bench():
	if bench_flipped:
		draw_set_transform(Vector2(480, 544), PI)
		art("bench", Rect2(-50, -26, 100, 52))
		draw_set_transform(Vector2.ZERO, 0.0)
	else:
		art("bench", Rect2(430, 518, 100, 52))
func draw_outdoor_entities():
	var items = [{"y":300.0, "kind":"pines"}, {"y":398.0, "kind":"lamps"}, {"y":543.0, "kind":"snowman"}, {"y":570.0, "kind":"bench"}, {"y":boat_pos.y + 14.0, "kind":"boat"}, {"y":car_pos.y + 16.0, "kind":"car"}, {"y":player.y, "kind":"player"}]
	for g in guards:
		if g.room == room and g.area == area:
			items.append({"y":g.pos.y, "kind":"guard", "guard":g})
	items.sort_custom(func(a, b): return a.y < b.y)
	for item in items:
		match item.kind:
			"pines": draw_outdoor_pines()
			"lamps": draw_outdoor_lamps()
			"snowman": draw_outdoor_snowman()
			"bench": draw_outdoor_bench()
			"boat": draw_boat()
			"car": draw_car()
			"player": draw_player()
			"guard": draw_guard(item.guard)
func draw_living_couch():
	if couch_messed[room]:
		draw_set_transform(Vector2(480, 307.5), PI)
		art("couch", Rect2(-120, -37.5, 240, 75))
		draw_set_transform(Vector2.ZERO, 0.0)
		draw_rect(Rect2(398, 357, 30, 17), Color("#243b28"))
		draw_rect(Rect2(402, 359, 22, 11), Color("#93b954"))
		draw_rect(Rect2(566, 370, 30, 17), Color("#243b28"))
		draw_rect(Rect2(570, 372, 22, 11), Color("#b6cb63"))
	else:
		art("couch", Rect2(360, 270, 240, 75))

func draw_living_table():
	if table_flipped[room]:
		draw_set_transform(Vector2(145, 375), PI)
		art("table", Rect2(-60, -35, 120, 70))
		draw_set_transform(Vector2.ZERO, 0.0)
	else:
		art("table", Rect2(85, 340, 120, 70))
	

func draw_living_entities():
	var items = [{"y":235.0, "kind":"tree"}, {"y":329.0, "kind":"couch"}, {"y":394.0, "kind":"table"}, {"y":player.y, "kind":"player"}]
	for g in guards:
		if g.room == room and g.area == area:
			items.append({"y":g.pos.y, "kind":"guard", "guard":g})
	for gift in gifts:
		if gift.room == room and not gift.taken:
			items.append({"y":gift.pos.y + 6.0, "kind":"gift", "gift":gift})
	items.sort_custom(func(a, b): return a.y < b.y)
	for item in items:
		match item.kind:
			"tree": draw_house_tree()
			"couch": draw_living_couch()
			"table": draw_living_table()
			"player": draw_player()
			"guard": draw_guard(item.guard)
			"gift": art("present%d" % item.gift.kind, Rect2(item.gift.pos - Vector2(20, 22), Vector2(40, 44)))

func _draw():
	draw_rect(Rect2(0, 0, 960, 600), Color("#101d30"))
	if tex.is_empty():
		return
	if room < 0:
		for y in range(0, 300, 4):
			draw_rect(Rect2(0, y, 960, 4), Color("#687ea7").lerp(Color("#c0dfe0"), float(y) / 300.0))
		draw_colored_polygon(PackedVector2Array([Vector2(0, 300), Vector2(0, 235), Vector2(90, 165), Vector2(145, 70), Vector2(198, 168), Vector2(260, 212), Vector2(355, 112), Vector2(420, 188), Vector2(505, 135), Vector2(590, 225), Vector2(670, 126), Vector2(720, 48), Vector2(770, 150), Vector2(840, 205), Vector2(910, 145), Vector2(960, 190), Vector2(960, 300)]), Color("#526895"))
		draw_colored_polygon(PackedVector2Array([Vector2(112, 130), Vector2(145, 70), Vector2(176, 126), Vector2(158, 116), Vector2(148, 129), Vector2(136, 115)]), Color("#e0f4ff"))
		draw_colored_polygon(PackedVector2Array([Vector2(690, 100), Vector2(720, 48), Vector2(751, 111), Vector2(734, 100), Vector2(722, 114), Vector2(709, 98)]), Color("#e0f4ff"))
		draw_colored_polygon(PackedVector2Array([Vector2(0, 300), Vector2(0, 268), Vector2(80, 245), Vector2(150, 275), Vector2(260, 237), Vector2(335, 270), Vector2(450, 242), Vector2(530, 270), Vector2(645, 242), Vector2(735, 275), Vector2(840, 238), Vector2(960, 268), Vector2(960, 300)]), Color("#416280"))
		for x in range(0, 960, 32):
			for y in range(300, 600, 32):
				draw_texture_rect_region(tex["snow-tilemap"], Rect2(x, y, 32, 32), Rect2(0, 0, 16, 16))
		draw_pond()
		for i in range(3):
			ground_ellipse(Vector2(HOUSE_X[i], 312), 92.0, 0.16, Color(0.03, 0.08, 0.15, 0.28))
		for x in [65.0, 895.0]:
			ground_ellipse(Vector2(x, 303), 38.0, 0.22, Color(0.03, 0.08, 0.15, 0.3))
		ground_ellipse(Vector2(480, 569), 58.0, 0.2, Color(0.03, 0.08, 0.15, 0.25))
		ground_ellipse(Vector2(849, 545), 34.0, 0.25, Color(0.03, 0.08, 0.15, 0.25))
		ground_ellipse(car_pos + Vector2(0, 22), 34.0, 0.3, Color(0.03, 0.08, 0.15, 0.25))
		for i in range(2):
			if not lamps_down[i]:
				var light_pos = Vector2([89.0, 871.0][i], 392)
				ground_ellipse(light_pos, 54.0, 0.45, Color(1.0, 0.67, 0.2, 0.08))
				ground_ellipse(light_pos, 28.0, 0.45, Color(1.0, 0.78, 0.34, 0.11))
		for i in range(3):
			draw_texture_rect_region(tex["house1"], Rect2(HOUSE_X[i] - 94, 80, 188, 230), Rect2(0, 0, tex["house1"].get_width() / 7.0, tex["house1"].get_height()))
			
		draw_outdoor_entities()
		
	elif area == 0:
		draw_rect(Rect2(0, 0, 960, 600), Color("#71563d"))
		for x in range(0, 960, 32):
			for y in range(90, 600, 32):
				draw_texture_rect_region(tex["floor-tile"], Rect2(x, y, 32, 32), Rect2(0, 0, 16, 16))
		draw_rect(Rect2(0, 0, 960, 102), Color("#3d2830"))
		draw_rect(Rect2(0, 102, 960, 10), Color(0.03, 0.04, 0.09, 0.35))
		draw_rect(Rect2(0, 112, 960, 6), Color(0.03, 0.04, 0.09, 0.14))
		draw_room_doors()
		draw_rect(Rect2(306, 226, 360, 180), Color(0.02, 0.035, 0.08, 0.30))
		art("rug", Rect2(300, 220, 360, 180))
		draw_rect(Rect2(365, 306, 155, 10), Color(0.02, 0.035, 0.08, 0.35))
		draw_rect(Rect2(520, 340, 80, 10), Color(0.02, 0.035, 0.08, 0.35))
		draw_rect(Rect2(90, 348, 120, 70), Color(0.02, 0.035, 0.08, 0.35))
		draw_rect(Rect2(430, 535, 100, 65), Color("#8c302d"))
		
	else:
		draw_bedroom()
	if room >= 0:
		if area == 0:
			draw_living_entities()
		else:
			draw_bedroom_entities()
	for particle in particles:
		if particle.room == room and particle.get("area", 0) == area:
			draw_rect(Rect2(particle.pos - Vector2(3, 3), Vector2(6, 6)), particle.color)
	draw_hud()
	var hint = prompt()
	if message_time > 0.0:
		hint = message
	if hint != "":
		draw_rect(Rect2(220, 548, 520, 38), Color(0.05, 0.11, 0.16, 0.88))
		label_at(Vector2(240, 574), hint, 18)
	if state != "playing":
		draw_overlay()
func draw_card_art(p: int, c: Color):
	var white = Color("#f6f4dc")
	match p:
		0:
			draw_colored_polygon(PackedVector2Array([Vector2(72, 76), Vector2(119, 76), Vector2(119, 132), Vector2(144, 143), Vector2(144, 159), Vector2(69, 159), Vector2(69, 143), Vector2(80, 130)]), c)
			draw_rect(Rect2(69, 151, 75, 9), white)
			for j in range(3):
				draw_line(Vector2(48 - j * 4, 100 + j * 15), Vector2(70, 100 + j * 15), white, 3.0)
		1:
			draw_circle(Vector2(88, 132), 24, c)
			draw_circle(Vector2(125, 95), 20, c)
			draw_circle(Vector2(68, 108), 6, white); draw_circle(Vector2(78, 100), 5, white); draw_circle(Vector2(88, 97), 4, white)
			draw_circle(Vector2(110, 71), 6, white); draw_circle(Vector2(121, 66), 5, white); draw_circle(Vector2(132, 67), 4, white)
		2:
			draw_colored_polygon(PackedVector2Array([Vector2(105, 163), Vector2(61, 121), Vector2(61, 96), Vector2(71, 82), Vector2(89, 80), Vector2(105, 94), Vector2(121, 80), Vector2(139, 82), Vector2(150, 96), Vector2(150, 121)]), c)
			draw_rect(Rect2(100, 100, 10, 35), white); draw_rect(Rect2(88, 112, 34, 10), white)
		3:
			for j in range(4):
				draw_line(Vector2(73, 125 + j * 9), Vector2(137, 118 + j * 9), c, 5.0)
			for j in range(3):
				var v = Vector2.from_angle(j * PI / 3.0) * 25.0
				draw_line(Vector2(105, 91) - v, Vector2(105, 91) + v, white, 4.0)
		4:
			draw_arc(Vector2(100, 147), 47, PI, PI * 1.8, 24, c, 7.0)
			draw_colored_polygon(PackedVector2Array([Vector2(141, 79), Vector2(155, 106), Vector2(122, 100)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(69, 134), Vector2(104, 134), Vector2(104, 151), Vector2(124, 158), Vector2(124, 168), Vector2(66, 168)]), white)
		5:
			draw_rect(Rect2(80, 109, 50, 45), c); draw_rect(Rect2(75, 100, 60, 12), white)
			draw_rect(Rect2(101, 100, 8, 54), white)
			draw_line(Vector2(43, 92), Vector2(68, 110), white, 7.0); draw_line(Vector2(43, 111), Vector2(68, 121), white, 7.0)
			draw_line(Vector2(142, 82), Vector2(151, 82), c, 3.0); draw_line(Vector2(146, 77), Vector2(146, 87), c, 3.0)
func draw_reward():
	draw_rect(Rect2(0, 0, 960, 600), Color(0.025, 0.025, 0.09, 0.88))
	var colors = [Color("#66d6c9"), Color("#f65cdd"), Color("#edc668")]
	for i in range(3):
		var progress: float = 1.0 if state == "choice" else clampf((1.05 - choice_delay - float(i) * 0.2) / 0.5, 0.0, 1.0)
		if progress <= 0.0:
			continue
		var active: bool = state == "choice" and i == (choice_hover if choice_hover >= 0 else choice_cursor)
		var selected: bool = choice_selected == i
		var pulse: float = sin((0.34 - choice_anim) / 0.34 * PI) if selected else 0.0
		var scale: float = 1.0 + (0.045 if active else 0.0) + pulse * 0.09
		var x: float = 127.0 + i * 240.0 - (scale - 1.0) * 105.0
		var y: float = 150.0 + (1.0 - progress) * 70.0 - (scale - 1.0) * 150.0 + (sin(choice_clock * 3.0 + i) * 3.0 if active and not selected else 0.0)
		var c: Color = colors[i]
		var perk: int = offered[i]
		draw_set_transform(Vector2(x, y), 0.0, Vector2(scale, scale))
		draw_rect(Rect2(7, 10, 210, 300), Color(0.0, 0.0, 0.03, 0.5))
		draw_rect(Rect2(0, 0, 210, 300), Color("#172b42"))
		draw_rect(Rect2(0, 0, 210, 8), c)
		draw_rect(Rect2(8, 8, 194, 284), c if active else Color("#49677d"), false, 2.0)
		draw_rect(Rect2(16, 18, 178, 204), Color("#233d55"))
		draw_circle(Vector2(105, 122), 75.0, Color("#1b304a"))
		draw_arc(Vector2(105, 122), 70.0, 0.0, TAU, 48, c, 2.0)
		draw_card_art(perk, c)
		label_at(Vector2(18, 259), PERKS[perk], 19, Color("#fff3cf"))
		draw_line(Vector2(18, 272), Vector2(192, 272), c, 2.0)
		draw_circle(Vector2(20, 284), 3.0, c); draw_circle(Vector2(105, 284), 3.0, c); draw_circle(Vector2(190, 284), 3.0, c)
		if choice_selected >= 0 and not selected:
			draw_rect(Rect2(0, 0, 210, 300), Color(0.0, 0.0, 0.02, 0.55))
		draw_set_transform(Vector2.ZERO)
func draw_intro():
	draw_rect(Rect2(0, 0, 960, 600), Color(0.015, 0.025, 0.06, 0.80))
	draw_rect(Rect2(121, 84, 736, 450), Color(0.0, 0.0, 0.0, 0.45))
	draw_rect(Rect2(112, 76, 736, 450), Color("#13273b"))
	draw_rect(Rect2(112, 76, 736, 450), Color("#6fe5d0"), false, 3.0)
	draw_rect(Rect2(112, 76, 736, 7), Color("#ffbd55"))
	label_at(Vector2(145, 135), "YULE HEIST", 42, Color("#ffe49b"))
	label_at(Vector2(145, 163), "A snowy night in Lanternfolk Village", 18, Color("#b9d8df"))
	draw_rect(Rect2(145, 184, 210, 84), Color("#203c50"))
	draw_rect(Rect2(374, 184, 210, 84), Color("#203c50"))
	draw_rect(Rect2(603, 184, 210, 84), Color("#203c50"))
	draw_rect(Rect2(145, 184, 210, 4), Color("#6fe5d0"))
	draw_rect(Rect2(374, 184, 210, 4), Color("#ffbd55"))
	draw_rect(Rect2(603, 184, 210, 4), Color("#ff658a"))
	label_at(Vector2(160, 215), "01  SCOUT", 18, Color("#6fe5d0"))
	label_at(Vector2(389, 215), "02  STEAL", 18, Color("#ffce75"))
	label_at(Vector2(618, 215), "03  ESCAPE", 18, Color("#ff8ca6"))
	label_at(Vector2(160, 246), "Watch their awareness", 15, Color("#e2f2ed"))
	label_at(Vector2(389, 246), "Three houses, nine gifts", 15, Color("#e2f2ed"))
	label_at(Vector2(618, 246), "Leave with 3 or risk all 9", 15, Color("#e2f2ed"))
	label_at(Vector2(145, 302), "CONTROLS", 15, Color("#6fe5d0"))
	label_at(Vector2(145, 331), "ARROWS / WASD   MOVE", 17, Color("#f3f7ed"))
	label_at(Vector2(480, 331), "SHIFT   SNEAK", 17, Color("#f3f7ed"))
	label_at(Vector2(145, 361), "SPACE   DASH", 17, Color("#f3f7ed"))
	label_at(Vector2(480, 361), "E   ENTER / EXIT / ESCAPE", 17, Color("#f3f7ed"))
	label_at(Vector2(145, 391), "F   MISCHIEF (NOISY)", 17, Color("#f3f7ed"))
	if outdoor_extras_enabled:
		label_at(Vector2(480, 391), "C   CAR       B   BOAT", 17, Color("#f3f7ed"))
	label_at(Vector2(145, 421), "R   RESTART", 17, Color("#b9d8df"))
	label_at(Vector2(480, 421), "ESC / F11   FULLSCREEN", 17, Color("#b9d8df"))
	var glow = 0.82 + 0.18 * sin(Time.get_ticks_msec() / 450.0)
	draw_rect(Rect2(145, 455, 668, 42), Color(1.0, 0.74, 0.32, glow))
	label_at(Vector2(370, 483), "ENTER   START HEIST", 20, Color("#13273b"))
func draw_overlay():
	if state == "reveal" or state == "choice":
		draw_reward()
		return
	if state == "intro":
		draw_intro()
		return
	var won = state == "won"
	var accent = Color("#ffbd55") if won else Color("#ff658a")
	draw_rect(Rect2(0, 0, 960, 600), Color(0.015, 0.025, 0.06, 0.82))
	draw_rect(Rect2(138, 96, 700, 430), Color(0, 0, 0, 0.42))
	draw_rect(Rect2(130, 88, 700, 430), Color("#13273b"))
	draw_rect(Rect2(130, 88, 700, 430), accent, false, 3.0)
	draw_rect(Rect2(130, 88, 700, 7), accent)
	label_at(Vector2(165, 133), "RUN COMPLETE" if won else "RUN OVER", 16, accent)
	var heading = "A FULL HAUL!" if won and score == 9 else ("A DARING GETAWAY!" if won else "CAUGHT THIS TIME")
	label_at(Vector2(165, 179), heading, 34, Color("#fff3cf"))
	label_at(Vector2(165, 211), "You escaped with the goods." if won else "The run is over. A fresh village awaits.", 18, Color("#b9d8df"))
	draw_rect(Rect2(165, 239, 630, 118), Color("#203c50"))
	label_at(Vector2(190, 290), "%d / 9" % score, 38, Color("#fff3cf"))
	label_at(Vector2(190, 327), "PRESENTS ESCAPED" if won else "PRESENTS COLLECTED", 15, Color("#b9d8df"))
	label_at(Vector2(495, 277), "HOUSES CLEARED", 15, Color("#6fe5d0"))
	label_at(Vector2(495, 307), "%d / 3" % cleared.count(true), 24, Color("#fff3cf"))
	label_at(Vector2(660, 277), "HEARTS LEFT", 15, Color("#ff8ca6"))
	label_at(Vector2(660, 307), str(lives), 24, Color("#fff3cf"))
	for i in range(9):
		draw_rect(Rect2(165 + i * 70, 379, 56, 14), accent if i < score else Color("#304e60"))
	var glow = 0.82 + 0.18 * sin(Time.get_ticks_msec() / 450.0)
	var button = Color(1.0, 0.74, 0.32, glow) if won else Color(1.0, 0.4, 0.54, glow)
	draw_rect(Rect2(165, 430, 630, 48), button)
	label_at(Vector2(378, 461), "ENTER   NEW RUN", 20, Color("#13273b"))

func draw_hud():
	var panel_w = maxf(130.0, 24.0 + max_lives * 30.0)
	draw_rect(Rect2(12, 10, panel_w, 72), Color(0.03, 0.07, 0.1, 0.78))
	draw_rect(Rect2(12, 10, panel_w, 72), Color("#caa969"), false, 2.0)
	for i in range(max_lives):
		draw_heart(Vector2(24 + i * 30, 17), i < lives)
	draw_rect(Rect2(24, 52, 22, 19), Color("#b93442"))
	draw_rect(Rect2(24, 52, 22, 19), Color("#160f20"), false, 2.0)
	draw_rect(Rect2(33, 51, 4, 20), Color("#f9d878"))
	draw_rect(Rect2(24, 57, 22, 3), Color("#f9d878"))
	label_at(Vector2(54, 69), "%d / 9" % score, 18, Color("#fff1c4"))
	draw_rect(Rect2(798, 10, 150, 72), Color(0.03, 0.07, 0.1, 0.78))
	draw_rect(Rect2(798, 10, 150, 72), Color("#caa969"), false, 2.0)
	var charge = clampf(1.0 - dash_cd / maxf(1.25, 3.5 * cooldown), 0.0, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(815, 17), Vector2(825, 17), Vector2(820, 27), Vector2(827, 27), Vector2(814, 43), Vector2(817, 32), Vector2(810, 32)]), Color("#f9d878"))
	label_at(Vector2(834, 28), "DASH", 12, Color("#fff1c4"))
	draw_rect(Rect2(834, 34, 98, 8), Color("#192834"))
	draw_rect(Rect2(836, 36, 94 * charge, 4), Color("#f9d878"))
	draw_colored_polygon(PackedVector2Array([Vector2(819, 49), Vector2(826, 58), Vector2(824, 68), Vector2(817, 72), Vector2(810, 68), Vector2(808, 61), Vector2(814, 52), Vector2(815, 60)]), Color("#f7804f"))
	label_at(Vector2(834, 68), "HEAT %d" % cleared.count(true), 14, Color("#fff1c4"))
func draw_heart(pos: Vector2, full: bool):
	draw_set_transform(pos)
	var outer = PackedVector2Array([Vector2(0, 5), Vector2(4, 5), Vector2(4, 1), Vector2(10, 1), Vector2(12, 3), Vector2(14, 1), Vector2(20, 1), Vector2(20, 5), Vector2(24, 5), Vector2(24, 13), Vector2(20, 17), Vector2(16, 21), Vector2(12, 25), Vector2(8, 21), Vector2(4, 17), Vector2(0, 13)])
	draw_colored_polygon(outer, Color("#160f20"))
	var inner = PackedVector2Array([Vector2(3, 7), Vector2(6, 7), Vector2(6, 4), Vector2(9, 4), Vector2(12, 7), Vector2(15, 4), Vector2(18, 4), Vector2(18, 7), Vector2(21, 7), Vector2(21, 12), Vector2(12, 21), Vector2(3, 12)])
	draw_colored_polygon(inner, Color("#e74653") if full else Color("#593746"))
	draw_rect(Rect2(5, 7, 3, 3), Color("#ffb4a6") if full else Color("#795765"))
	draw_set_transform(Vector2.ZERO)
	
