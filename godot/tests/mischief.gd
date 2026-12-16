# godot --headless --path godot --script res://tests/mischief.gd
extends "res://tests/heist.gd"

func suite():
	game = load("res://game3d.tscn").instantiate()
	root.add_child(game)
	seed(1225)
	tap(KEY_ENTER)
	var village = game.village
	var tricks = village.mischief
	var start_solids = village.solids.size()
	var kinds := {}
	var shops := 0
	for target in tricks.targets:
		var spot = approach(target)
		check(spot != null, "reachable %s interaction by %s" % [target.kind, target.base])
		if spot == null:
			continue
		if target.node.name.begins_with("Shop"):
			shops += 1
		kinds[target.kind] = true
		game.player = spot
		tap(KEY_F)
		check(target.time > 0 and game.hero3d.prank_time > 0 and tricks.scatter.pieces.size() == 6,
			"prompt triggers its own prank at %s" % spot)
		tricks.tick(0.1, village)
		if target.kind == "holly":
			check(not game.blocked(target.base.get_center()), "flattened shrub clears its collision")
		elif target.kind == "mill":
			check(absf(village.landmarks.sails.rotation.z) > 1, "mill spins backwards")
		else:
			check(target.node.transform != target.pose, "visible reaction at %s" % spot)
		tricks.tick(2.0, village)
		check(tricks.scatter.pieces.is_empty() and tricks.moving.is_empty(), "debris settles and expires")
		if target.kind != "holly":
			check(target.node.transform.is_equal_approx(target.pose), "rest pose restored")
	check(shops == village.streets.plots.size(), "every storefront has a reachable prank")
	check(kinds.size() == tricks.TRICKS.size(), "all types exercised")
	check(game.score == 0 and game.cleared.count(true) == 0 and game.bells.count(true) == 0,
		"street mischief cannot award gifts, heat or bell progress")
	tap(KEY_R)
	check(village.solids.size() == start_solids and tricks.flattened.is_empty(), "reset restores shrubs")
	check(priority_and_noise() == true, "pranks alongside E actions")
	check(tumble() == true, "snowman tumble")
	print("Mischief: %d targets, %d kinds, %d checks, %d failures" % [tricks.targets.size(), kinds.size(), checks, failures])
	return failures == 0


func approach(target):
	var tricks = game.village.mischief
	for side in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		var p = target.base.get_center() + side * (target.base.size * 0.5 + Vector2.ONE * 25)
		if not game.outdoor_bounds().has_point(p) or game.blocked(p):
			continue
		game.player = p
		if tricks.nearest(p) == target and tricks.TRICKS[target.kind][0] in game.prompt():
			return p
	return null


func priority_and_noise():
	var patrol = game.guards[0]
	patrol.pos = Vector2(320, 355)
	game.player = Vector2(480, 335)
	check("RING AND RUN" in game.prompt() and "SNEAK" in game.prompt(), "door actions coexist")
	tap(KEY_F)
	check(patrol.listen > 0 and patrol.noise == Vector2(480, 285), "resident hears the knock at the door")
	check(game.room == -1 and "SNEAK" in game.prompt(), "F leaves entry available")
	tap(KEY_E)
	check(game.room == 1, "E still enters")
	tap(KEY_E)
	game.player = Vector2(915, 550)
	check("JINGLE" in game.prompt() and "NEED 3" in game.prompt(), "sleigh actions coexist")
	tap(KEY_F)
	tap(KEY_E)
	check(game.state == "playing" and game.score == 0, "jingle cannot unlock escape")
	tap(KEY_R)
	var tricks = game.village.mischief
	check(tricks.moving.is_empty() and tricks.scatter.pieces.is_empty(), "restart cancels all pranks")
	return true


func tumble():
	var village = game.village
	act(Vector2(800, 510), KEY_F, "TOPPLE SNOWMAN")
	step(19)
	check(game.snowman_down and not game.blocked(village.SNOWMAN), "fallen snowman clears the path")
	check(village.hat.position.y > 1.0 and village.snowman.rotation.z > 0.5, "hat flies off mid-tumble")
	step(45)
	check(village.hat.position.y < 0.1 and village.snowman.rotation.z > 1.4, "hat and snowman land")
	tap(KEY_R)
	step()
	return game.blocked(village.SNOWMAN) and is_equal_approx(village.hat.position.y, 0.76)
