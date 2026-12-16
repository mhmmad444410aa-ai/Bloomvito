extends Node2D
# One shared radial sprite keeps the lights in a single canvas batch.
var clock=0.0
var sprite=GradientTexture2D.new()
func _ready():
	var g=Gradient.new()
	g.offsets=PackedFloat32Array([0,.11,.18,.31,1])
	g.colors=PackedColorArray([Color("ffffef"),Color("fff7b9"),Color("ffcf57b0"),Color("ffc14e60"),Color("ffbc4100")])
	sprite.gradient=g
	sprite.width=96
	sprite.height=96
	sprite.fill=GradientTexture2D.FILL_RADIAL
	sprite.fill_from=Vector2(.5,.5)
	sprite.fill_to=Vector2(.5,0)

func _process(dt):
	clock+=dt
	queue_redraw()

func _draw():
	var s=get_viewport_rect().size
	for i in 28:
		var phase=i*2.399
		var cycle=clock*(.54+.07*(i%6))+phase
		var p=Vector2(.03+.185*fposmod(phase,1.),.13+.78*fposmod(i*.378,1.))*s
		if i%2:p.x=s.x-p.x
		p+=Vector2(11*cos(cycle),17*sin(cycle*.61))
		var light=.5+.5*sin(cycle*1.85)
		var extent=Vector2.ONE*(11.+light*16.)
		draw_texture_rect(sprite,Rect2(p-extent*.5,extent),false,Color(1,1,1,light))
