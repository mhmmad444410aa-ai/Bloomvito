extends SceneTree
# Keep every visible petal inside the adaptive icon's 66 dp safe circle.
func _initialize():
	var art=Image.load_from_file("res://audit/art/foreground.png")
	art.convert(Image.FORMAT_RGBA8)
	art.resize(352,352,Image.INTERPOLATE_LANCZOS)
	var layer=Image.create(432,432,false,Image.FORMAT_RGBA8)
	layer.fill(Color.TRANSPARENT)
	layer.blit_rect(art,Rect2i(0,0,352,352),Vector2i(40,40))
	for row in 432:
		for col in 432:
			if layer.get_pixel(col,row).a>.15 and Vector2(col+.5,row+.5).distance_to(Vector2(216,216))>132:
				printerr("Adaptive icon exceeds safe radius at ",col,", ",row)
				quit(1)
				return
	quit(layer.save_png("res://lotus_foreground.png"))
