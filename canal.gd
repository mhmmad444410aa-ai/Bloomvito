extends RefCounted
# Cross-section in tile units. A single strip joins the floor to both gilded lips.
const PROFILE=[
	[-.224,.055,"74462d"],[-.224,.179,"b8723a"],[-.218,.208,"e09d51"],
	[-.202,.221,"ffdf89"],[-.168,.221,"ffebae"],[-.15,.205,"ecb258"],
	[-.148,.142,"915329"],[-.137,.14,"142f48"],[-.10,.132,"204660"],
	[0.,.124,"305a73"],[.10,.132,"204660"],[.137,.14,"142f48"],
	[.148,.142,"915329"],[.15,.205,"ecb258"],[.168,.221,"ffebae"],
	[.202,.221,"ffdf89"],[.218,.208,"e09d51"],[.224,.179,"b8723a"],[.224,.055,"74462d"]
]
var cache={}
var finish=StandardMaterial3D.new()

func _init():
	finish.vertex_color_use_as_albedo=true
	finish.vertex_color_is_srgb=true
	finish.roughness=.42
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED

func get_mesh(mask,fixture,span=1.):
	var key=Vector3i(mask,int(fixture),roundi(span*20))
	if cache.has(key):return cache[key]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(finish)
	var turn=[3,6,12,9].find(mask)
	if turn>=0 and not fixture:
		sweep(st,turn,true,0.)
	else:
		for k in 4:
			if mask&(1<<k):
				sweep(st,k,false,.192 if mask not in [5,10] else 0.)
	# The bend stays circular. Only the horizontal straight legs lengthen.
	if span>1.0:
		for k in [1,3]:
			if mask&(1<<k):sweep(st,k,false,.5,span*.5)
	collars(st,mask,span)
	st.index()
	st.generate_normals()
	cache[key]=st.commit()
	return cache[key]

func sweep(st,k,bend,start,end=.5):
	var steps=36 if bend else 1
	var row=[]
	for i in steps+1:
		var t=float(i)/steps
		var next=[]
		for pt in PROFILE:
			var point=Vector3(pt[0],pt[1],-lerpf(start,end,t))
			if bend:
				var angle=PI*(1.-t*.5)
				point=Vector3(.5,pt[1],-.5)+Vector3(cos(angle),0,sin(angle))*(.5+pt[0])
			next.append(point.rotated(Vector3.UP,-k*PI/2))
		if i>0:
			for j in PROFILE.size()-1:
				for idx in [0,2,1,1,2,3]:
					var column=j+idx%2
					st.set_color(Color(PROFILE[column][2]))
					st.add_vertex(next[column] if idx>1 else row[column])
		row=next

# Edge collars are part of the cached mesh so rotating a bend costs one draw.
func collars(st,mask,span):
	var corners=BoxMesh.new().get_mesh_arrays()
	for k in 4:
		if not mask&(1<<k):continue
		for side in [-1,1]:
			for index in corners[Mesh.ARRAY_INDEX]:
				var point=corners[Mesh.ARRAY_VERTEX][index]*Vector3(.106,.184,.076)
				point+=Vector3(.183*side,.15,.048-.5*(span if k%2 else 1.))
				st.set_color(Color("ffe59f"))
				st.add_vertex(point.rotated(Vector3.UP,-k*PI/2))
