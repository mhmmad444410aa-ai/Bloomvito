extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var game=load('res://main.gd').new()
	game.save_path="user://storetest.cfg"
	root.add_child(game)
	game.prefs[1]=0
	game.stars.fill(0)
	game.owned=1
	game.legacy_gifts=1
	game.prefs[4]=0
	game.shop()
	await process_frame
	game.buy(1)
	assert(game.owned==1 and game.prefs[4]==0 and game.wallet()==0)
	for i in 3:
		game.stars[i]=3
	game.shop()
	await process_frame
	for b in game.ui.get_children():
		if b is Button and "8" in b.caption.text and not b.disabled:b.pressed.emit()
	assert(game.owned==3 and game.prefs[4]==1 and game.wallet()==1)
	game.restore()
	assert(game.prefs[4]==1 and game.wallet()==1 and game.owned==3)
	game.buy(0)
	assert(game.prefs[4]==0 and game.wallet()==1)
	game.buy(1)
	assert(game.prefs[4]==1 and game.wallet()==1)
	var legacy=ConfigFile.new()
	for i in 6:legacy.set_value("game",str(5+i),3)
	legacy.set_value("game","4",2)
	assert(legacy.save(game.save_path)==OK)
	game.restore()
	assert(game.owned==7 and game.legacy_gifts==7 and game.prefs[4]==2 and game.wallet()==18)
	game.legacy_gifts=1
	game.owned=1
	game.stars.fill(3)
	assert(game.wallet()==144)
	for item in 6:
		game.buy(item)
		assert(game.prefs[4]==item)
		await process_frame
	game.restore()
	assert(game.wallet()==12 and game.owned==63 and game.prefs[4]==5)
	for lang in 5:
		game.prefs[0]=lang
		game.shop()
		await process_frame
		for child in game.ui.get_children():
			assert(game.ui.size==Vector2(1280,720))
			assert(root.get_visible_rect().encloses(child.get_global_rect()))
			if child is Button:assert(child.get_global_rect().grow(3).encloses(child.caption.get_global_rect()))
	print("PASS shop all 6 purchases, balance 12, all 5 languages")
	print("PASS main integration: Insufficient, new purchase, equipped, saved, switched and legacy migration")
	quit()
