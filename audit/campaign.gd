extends SceneTree
# Run on a fresh test save. Accelerated scene time keeps the actual UI,
# water tweens, result, reward and unlock paths under test in headless CI.
func _initialize():
	run.call_deferred()

func run():
	var game=load("res://main.gd").new()
	game.save_path="user://campaign_test.cfg"
	root.add_child(game)
	game.stars.fill(0)
	game.tokens.fill(2)
	game.prefs=[1,0,0,1,0]
	game.owned=1
	game.legacy_gifts=1
	game.save()
	Engine.time_scale=90.
	var count=0
	for l in game.COUNT:
		assert(game.unlocked()==l and game.wallet()==l*3)
		game.start(l)
		assert(game.screen=="play" and game.net.moves==0 and game.history.is_empty())
		for cell in game.net.plan():
			var p=game.garden.cam.unproject_position(game.garden.point(cell)+Vector3.UP*.21)
			assert(game.garden.pick(p)==cell)
			game.click_at(p)
			count+=1
			for frame in 40:
				await process_frame
				if not game.busy:break
			assert(not game.busy and not game.net.lost,str([l,cell]))
		assert(game.screen=="result" and game.stars[l]==3,str([l,game.net.need]))
		assert(game.wallet()==(l+1)*3)
		game.restore()
		assert(game.wallet()==(l+1)*3)
		if l==0:
			game.start(0)
			game.tap(11)
			game.send(game.net.source)
			while game.busy:await process_frame
			assert(game.screen=="result" and game.wallet()==3)
		if l%8==7:print("GARDEN ",l+1," wallet=",game.wallet())
	assert(game.total()==144)
	game.start(47)
	game.ask_hint()
	assert(game.tokens[47]==1)
	game.retry()
	game.ask_hint()
	game.start(47)
	game.restore()
	game.ask_hint()
	assert(game.suggestion.is_empty() and game.tokens[47]==0 and game.tokens[46]==2)
	print("CAMPAIGN PASS ",count," taps, all results / stars / replay / hint limits")
	quit()
