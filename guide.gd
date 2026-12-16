extends Node2D

var garden
var net
var focus=-1
var action=""
var shade=Color("ffe76d")
var ink=Color("082537")

func refresh(scene,state,tile,verb):
	garden=scene
	net=state
	focus=tile
	action=verb
	shade=Color("ff9a72") if action=="close" else Color("ffe76d")
	visible=true
	queue_redraw()

func project(p):
	return garden.cam.unproject_position(p)

func _draw():
	if not garden or not net:return
	var unit=project(Vector3.RIGHT).distance_to(project(Vector3.ZERO))
	# The corner symbol belongs to a switch tile, not a separate button.
	for i in net.splits:
		var c=project(garden.point(i)+Vector3(.5*garden.span-.18,.14,.30))
		draw_circle(c,.126*unit,Color("5e3414"),true,-1,true)
		draw_arc(c,.072*unit,-2.0,2.85,22,Color("ffebb2"),.023*unit,true)
		draw_colored_polygon([c+unit*Vector2(-.108,-.055),c+unit*Vector2(.003,-.103),c+unit*Vector2(-.018,-.008)],Color("ffebb2"))
	if focus<0:return
	var center=project(garden.point(focus)+Vector3.UP*.17)
	for x in [-1,1]:
		for y in [-1,1]:
			var corner=center+Vector2((.5*garden.span-.045)*x,.36*y)*unit
			var points=PackedVector2Array([corner-Vector2(.146*x,0)*unit,corner,corner-Vector2(0,.125*y)*unit])
			draw_polyline(points,ink,unit*.071,true)
			draw_polyline(points,shade,unit*.04,true)
	if action=="rotate":
		var pos=center+Vector2(0,-.035)*unit
		var end=Vector2.from_angle(.23)
		for color in [ink,shade]:
			var thick=.091 if color==ink else .049
			draw_arc(pos,unit*.234,-2.75,.23,42,color,unit*thick,true)
			var tip=pos+end*unit*.234
			var scale=unit*(.136 if color==ink else .094)
			draw_colored_polygon([tip+Vector2(-.23,.92)*scale,tip+Vector2(-.86,-.56)*scale,tip+Vector2(1.,-.17)*scale],color)

var shimmer:Tween
func flash():
	if shimmer and shimmer.is_running():shimmer.kill()
	shimmer=create_tween().set_loops(2)
	shimmer.tween_property(self,"modulate:a",.26,.13)
	shimmer.tween_property(self,"modulate:a",1.,.18)
