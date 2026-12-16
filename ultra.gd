extends SceneTree

func _initialize():
	run.call_deferred()

func capture(name):
	await process_frame
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	print("CAPTURE ",name," ",frame.get_size()," viewport ",root.size," scale ",root.scaling_3d_scale)
	if frame.get_size()!=Vector2i(3840,2160) or root.scaling_3d_scale!=1.0:
		quit(2)
		return
	if frame.save_png(ProjectSettings.globalize_path("res://../Bloomvito-0.5.0/screenshots/"+name+".png"))!=OK:quit(3)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../Bloomvito-0.5.0/screenshots"))
	var game=load("res://main.gd").new()
	game.save_path="user://ultra.cfg"
	root.add_child(game)
	game.tokens.fill(2)
	game.prefs=[1,0,0,0,0]
	game.quality()
	game.start(game.COUNT-1)
	for n in game.net.solution:game.tap(n)

	await create_timer(.35).timeout
	await capture("final")
	if "--one" in OS.get_cmdline_user_args():
		quit()
		return
	for i in 25:
		assert(game.garden.pick(game.garden.cam.unproject_position(game.garden.point(i)))==i)
	game.home()
	await create_timer(.3).timeout
	await capture("home")
	game.shop()
	await create_timer(.3).timeout
	await capture("shop")
	game.start(9)
	await create_timer(.3).timeout
	await capture("grove")
	quit()
