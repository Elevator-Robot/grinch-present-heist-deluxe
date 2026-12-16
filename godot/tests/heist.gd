# From the repository root run godot --headless --path godot --script res://tests/heist.gd
extends SceneTree

var game
var checks := 0
var failures := 0


func _initialize():
	_run.call_deferred()


func _run():
	# Script errors interrupt the current function and return null.
	quit(0 if suite() == true else 1)


func suite():
	game = load("res://game3d.tscn").instantiate()
	root.add_child(game)
	seed(1225)
	check(game.state == "intro", "starts at title")
	tap(KEY_ENTER)
	check(game.state == "playing", "Enter starts the run")
	for test in [movement, pursuit, capture, mischief, progression, sight, cover]:
		tap(KEY_R)
		check(test.call() == true, "%s finished" % test.get_method())
	print("Heist: %d checks, %d failures" % [checks, failures])
	return failures == 0


func check(condition, description):
	checks += 1
	if not condition:
		failures += 1
		push_error(description)


func key(code, pressed):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(code):
	key(code, true)
	key(code, false)


# Advance the actual scene at fixed intervals without waiting for wall time.
func step(frames := 1):
	for frame in frames:
		game._process(1.0 / 60.0)


func act(at: Vector2, code, hint: String):
	game.player = at
	check(not game.blocked(at) and hint in game.prompt(), "reachable %s prompt at %s" % [hint, at])
	tap(code)
	step()
	if code == KEY_E:
		check(actors_aligned() == true, "actors after E at %s" % at)


func actors_aligned():
	# Compare against the stage transform that puts props on the ground,
	# independent of the actor placement code. Only bedrooms are compacted.
	var floor_space = game.village if game.room < 0 else game.stage3d
	var scale = Vector3(0.65, 1, 0.65) if game.area > 0 else Vector3.ONE
	if not floor_space.scale.is_equal_approx(scale) or not game.hero3d.is_visible_in_tree():
		return false
	if not game.hero3d.global_position.is_equal_approx(floor_space.to_global(game.world_pos(game.player))):
		return false
	for i in game.guards.size():
		var g = game.guards[i]
		var model = game.resident_models[i]
		var present = g.room == game.room and g.area == game.area
		if model.is_visible_in_tree() != present:
			return false
		if present and not model.global_position.is_equal_approx(floor_space.to_global(game.world_pos(g.pos))):
			return false
	return true


func movement():
	var start = game.player
	key(KEY_D, true)
	key(KEY_SHIFT, true)
	step(6)
	var slow = game.player
	key(KEY_SHIFT, false)
	step(6)
	var normal = game.player
	check(start.x < slow.x and slow.x - start.x < normal.x - slow.x, "Shift reduces walking speed")
	tap(KEY_SPACE)
	key(KEY_D, false)
	step(6)
	check(game.player.x - normal.x > normal.x - slow.x, "Space dashes along the last direction")
	step(12)
	tap(KEY_SPACE)
	check(game.dash_time <= 0 and game.dash_cd > 0, "dash cooldown prevents a second dash")
	key(KEY_LEFT, true)
	key(KEY_UP, true)
	var before = game.player
	step(6)
	key(KEY_UP, false)
	key(KEY_LEFT, false)
	check(game.player.x < before.x and game.player.y < before.y, "diagonal arrow movement")
	check(actors_aligned() == true, "actors follow movement")
	var patrol = game.guards[0]
	check(patrol.pos != patrol.path[0] and not game.blocked(patrol.pos, true), "resident patrol moves")
	return true


func pursuit():
	var patrol = game.guards[0]
	# Far beyond the old standing limit, but still between the two new ranges.
	var start = game.player - Vector2(260, 0)
	patrol.pos = start
	patrol.idle = 5.0
	patrol.focus = game.player
	key(KEY_SHIFT, true)
	step(42)
	check(patrol.alert == 0.0 and not patrol.chasing, "sneaking at 260 avoids detection")
	key(KEY_SHIFT, false)
	step(15)
	check(patrol.alert > 0.0 and not patrol.chasing, "same position builds suspicion when standing")
	key(KEY_SHIFT, true)
	step(16)
	check(patrol.alert == 0.0, "suspicion decays when hidden")
	key(KEY_SHIFT, false)
	step(42)
	check(patrol.chasing and patrol.pos.x > start.x, "sustained exposure starts pursuit")
	act(Vector2(760, 330), KEY_E, "SNEAK")
	check(patrol.room == 2 and patrol.chasing, "patrol follows through front door")
	act(Vector2(360, 140), KEY_E, "KIDS")
	check(game.guards.filter(func(g): return g.room == 2 and g.area == 1 and g.chasing).size() == 3,
		"family joins pursuit through bedroom door")
	act(Vector2(480, 520), KEY_E, "LIVING")
	act(Vector2(480, 520), KEY_E, "VILLAGE")
	check(patrol.room == -1 and patrol.chasing, "pursuit follows back outside")
	game.player = Vector2(20, 460)
	step(60)
	check(patrol.chasing, "brief distance alone does not end pursuit")
	step(66)
	check(game.guards.all(func(g): return not g.chasing and g.room == g.home and g.area == g.home_area),
		"sustained distance returns all pursuers home")
	return true


func sight():
	var patrol = game.guards[0]
	patrol.pos = Vector2(120, 480)
	patrol.idle = 5.0
	patrol.focus = Vector2(400, 480)
	game.player = Vector2(520, 480)
	step(42)
	check(patrol.alert == 0 and not patrol.chasing, "sight has a finite range")
	game.player = Vector2(300, 350)
	step(42)
	check(patrol.alert == 0, "peripheral movement outside the original angle stays hidden")
	game.player = Vector2(250, 480)
	key(KEY_SHIFT, true)
	game.offered = [1]
	game.select_perk(0)
	step(70)
	check(game.inv == 0 and patrol.alert == 0, "Soft Steps conceals a sneaking player at 130")
	game.stealth = 1.0
	step(18)
	check(is_equal_approx(patrol.alert, 0.3) and not patrol.chasing, "normal sneak at 130 builds half alert")
	step(20)
	check(patrol.chasing, "even a sneaking target can be recognized at 130")
	key(KEY_SHIFT, false)
	return true


func cover():
	var patrol = game.guards[0]
	patrol.pos = Vector2(480, 350)
	patrol.idle = 5.0
	game.player = Vector2(480, 90)
	patrol.focus = game.player
	step(42)
	check(patrol.alert == 0 and not patrol.chasing, "cannot spot a player through a cottage")
	game.player = Vector2(740, 350)
	patrol.focus = game.player
	step(18)
	check(is_equal_approx(patrol.alert, 0.3), "same distance down an open street builds alert")
	game.player = Vector2(480, 90)
	step(6)
	check(is_zero_approx(patrol.angle) and is_equal_approx(patrol.alert, 0.15),
		"breaking sight interrupts tracking and drains suspicion")
	step(8)
	check(patrol.alert == 0, "back to unaware behind cover")
	check(not game.has_clear_sight(Vector2(10, 383), Vector2(185, 383)), "standing lamp blocks sight")
	game.lamps_down[0] = true
	check(game.has_clear_sight(Vector2(10, 383), Vector2(185, 383)), "toppled lamp opens sight")
	game.room = 0
	var resident = game.guards[1]
	resident.pos = Vector2(480, 240)
	resident.idle = 4.0
	game.player = Vector2(480, 400)
	resident.focus = game.player
	game.mischief_noise(game.player)
	step(42)
	check(resident.listen > 0 and resident.alert == 0, "noise through the sofa prompts listening only")
	resident.pos.x = 655
	game.player.x = 655
	resident.focus = game.player
	resident.listen = 0.0
	step(42)
	check(resident.chasing, "clear indoor sight at the same distance starts pursuit")
	game.area = 1
	check(not game.has_clear_sight(Vector2(170, 170), Vector2(170, 400)), "bed blocks sight in compact room")
	check(game.has_clear_sight(Vector2(350, 170), Vector2(350, 400)), "open aisle beside the bed")
	return true


func capture():
	var patrol = game.guards[0]
	for remaining in [2, 1, 0]:
		game.inv = 0
		patrol.pos = game.player
		patrol.chasing = true
		step()
		check(game.lives == remaining and not patrol.chasing and game.inv > 0, "capture resets pursuit")
		if remaining == 2:
			patrol.pos = game.player
			patrol.chasing = true
			var visible := true
			for frame in 24:
				step()
				visible = visible and game.hero3d.is_visible_in_tree()
			check(game.lives == 2 and visible, "invulnerability protects without hiding hero")
	check(game.state == "lost", "last heart ends run")
	tap(KEY_SPACE)
	check(game.state == "playing" and game.lives == 3, "Space restarts after loss")
	return true


func footprint(node_name: String, center: Vector2, size: Vector2):
	var prop = game.stage3d.get_node(node_name)
	check(prop.global_position.is_equal_approx(game.display_pos(center)), node_name + " centered")
	var base = prop.get_child(0).get_aabb().size
	check(Vector2(base.x, base.z).is_equal_approx(size / 100), node_name + " base size")
	for direction in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		var edge: Vector2 = center + size * direction * 0.5
		check(game.blocked(edge) and not game.blocked(edge + direction * 12), node_name + " edge at %s" % edge)


func mischief():
	for p in [Vector2(320, 520), Vector2(480, 544), Vector2(578, 540), Vector2(630, 540), Vector2(700, 530)]:
		game.player = p
		check(not game.blocked(p) and not game.blocked(p, true) and game.prompt() == "",
			"removed extras have no collision or prompts at %s" % p)
		for code in [KEY_B, KEY_C, KEY_F]:
			tap(code)
		check(not game.car_driving and not game.boat_riding and not game.bench_flipped,
			"removed extras have no interactions at %s" % p)
	var patrol = game.guards[0]
	patrol.pos = Vector2(280, 383)
	key(KEY_SHIFT, true)
	act(Vector2(120, 383), KEY_F, "LAMP")
	key(KEY_SHIFT, false)
	check(game.lamps_down[0] and not game.blocked(Vector2(89, 383)), "toppling lamp clears collision")
	check(patrol.listen > 0 and cos(patrol.angle) < -0.9, "nearby resident turns toward noise")
	act(Vector2(35, 310), KEY_F, "PINE")
	act(Vector2(800, 510), KEY_F, "SNOWMAN")
	check(game.pines_shaken[0] and game.snowman_down, "outdoor mischief persists")
	act(Vector2(200, 330), KEY_E, "SNEAK")
	footprint("Tree", Vector2(126, 250), Vector2(40, 30))
	footprint("Table", Vector2(145, 395), Vector2(120, 30))
	footprint("Sofa", Vector2(480, 320), Vector2(240, 50))
	act(Vector2(95, 200), KEY_F, "TREE")
	act(Vector2(145, 345), KEY_F, "TABLE")
	act(Vector2(480, 378), KEY_F, "COUCH")
	check(game.tree_messed[0] and game.table_flipped[0] and game.couch_messed[0], "living room mischief")
	for bedroom in [1, 2]:
		act(Vector2(360 * bedroom, 140), KEY_E, "KIDS" if bedroom == 1 else "MASTER")
		check(game.room == 0 and game.area == bedroom, "bedroom entry")
		footprint("Bed", Vector2(193, 280), Vector2(190, 140))
		# The top overhangs the narrower drawer cabinet.
		var top = game.stage3d.get_node("Dresser").get_child(1)
		check(top.position.z == 0 and is_equal_approx(top.get_aabb().size.z, 0.75)
			and is_equal_approx(top.get_aabb().size.x, 1.4)
			and top.get_parent().global_position.is_equal_approx(game.display_pos(Vector2(800, 267.5))),
			"dresser matches bedroom collision")
		act(Vector2(175, 385), KEY_F, "BED")
		act(Vector2(800, 205), KEY_F, "DRESSER")
		if bedroom == 1:
			check(game.kid_dresser_messed[0] and not game.bedroom_messed[0][0], "toys remain independent")
			act(Vector2(680, 420), KEY_F, "TOYS")
		check(game.bed_messed[0][bedroom - 1] and game.bedroom_messed[0][bedroom - 1], "bedroom mischief")
		act(Vector2(480, 520), KEY_E, "LIVING")
		check(game.area == 0 and game.player.x == 360 * bedroom, "return beside matching door")
	return true


func progression():
	act(Vector2(915, 550), KEY_E, "3")
	check(game.state == "playing", "cannot escape empty-handed")
	for target in [3, 9]:
		for house in range(target / 3):
			check(clear_house(house) == true, "clear house %d" % house)
		act(Vector2(915, 550), KEY_E, "ESCAPE")
		check(game.state == "won" and game.score == target, "escape with %d gifts" % target)
		tap(KEY_R)
		check(game.score == 0 and true not in game.cleared and game.gifts.all(func(g): return not g.taken),
			"R replaces gifts and clears progress")
	return true


func clear_house(house):
	act(Vector2(game.HOUSE_X[house], 335), KEY_E, "SNEAK")
	check(game.room == house and game.area == 0, "correct house")
	for gift in game.gifts:
		if gift.room == house:
			game.player = gift.pos
			step()
			check(gift.taken and not game.blocked(gift.pos), "gift pickup on walkable floor")
	check(game.score == 3 * (house + 1) and game.cleared[house] and game.state == "reveal",
		"three gifts clear the house")
	if house == 0:
		step(66)
	else:
		tap(KEY_ENTER)
	check(game.state == "choice", "reward timer and skip lead to cards")
	var perk = game.offered[1]
	if house == 0:
		tap(KEY_RIGHT)
		tap(KEY_ENTER)
	else:
		tap(KEY_2)
	step(24)
	var applied = [game.speed_bonus > 1, game.stealth < 1, game.max_lives > 3,
		game.cooldown < 1, game.dash_bonus > 1, game.reach > 29]
	check(applied[perk] and game.state == "playing" and game.inv > 0 and game.PERKS[perk] in game.message,
		"selected card grants perk and grace period")
	act(Vector2(480, 520), KEY_E, "VILLAGE")
	check(game.room == -1 and game.player.x == game.HOUSE_X[house], "exit at matching porch")
	return true
