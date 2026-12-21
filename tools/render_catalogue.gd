extends SceneTree
# Generate the browser thumbnail sheet from the exact in-game miniature meshes.
const C=preload("res://catalogue.gd")
const S=preload("res://granular.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var vp=SubViewport.new()
	vp.size=Vector2i(512,512)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.own_world_3d=true
	root.add_child(vp)
	var camera=Camera3D.new()
	vp.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=8.
	camera.position=Vector3(0,0,16)
	for k in C.ALL.size():
		var n=C.ALL[k]
		var node=Node3D.new()
		vp.add_child(node)
		g.rng.seed=27+k*412
		g.begin()
		if n in C.TREES:g.tree(Vector3.ZERO,1.,n)
		elif n in C.PLANTS:g.herb(Vector3.ZERO,1.,n)
		elif n in C.ANIMALS:g.creature(n)
		elif n in C.ROCKS:
			var sim=S.new()
			var cols=[]
			cols.resize(S.PLANE)
			cols.fill("")
			sim.load_columns(cols)
			sim.rock(1200,g.ROCKS.find(n))
			for step in 12:sim.tick()
			for i in sim.rocks[0]:
				var p=i%S.PLANE
				var pos=Vector3((p%S.N-24)*.12,sim.y(i)*.082,(int(p/S.N)-24)*.12)
				var color=Color(S.COLORS[sim.grid[i]]).lightened(float(hash(i)%10)*.012)
				g.shape(pos,Vector3(.12,.082,.12),color)
		else:g.home(Vector3.ZERO,n)
		if n in g.AQUATIC:
			for side in [-1,1]:g.shape(Vector3(-.255,0,side*.038),Vector3(.155,.028,.085),"91c9d5",1,Vector3(0,side*.52,0))
		if n in g.WINGS:
			for side in [-1,1]:g.shape(Vector3(-.02,.035,side*.1),Vector3(.11,.016,.185),"cbe2be",1)
		var rot=Basis.from_euler(Vector3(.31,-.49,0))
		var low=Vector2(INF,INF)
		var high=Vector2(-INF,-INF)
		for batch in g.batches:
			for entry in batch:
				var t:Transform3D=entry[0]
				for x in [-.5,.5]:
					for y in [-.5,.5]:
						for z in [-.5,.5]:
							var q=rot*(t*Vector3(x,y,z))
							low=low.min(Vector2(q.x,q.y))
							high=high.max(Vector2(q.x,q.y))
		var span=high-low
		var scale=.82/maxf(span.x,span.y)
		var centre=(high+low)*.5
		g.finish(node)
		node.basis=rot.scaled(Vector3.ONE*scale)
		node.position=Vector3(k%8-3.5-centre.x*scale,3.5-floor(k/8.)-centre.y*scale,0)
	for i in 5:await process_frame
	vp.get_texture().get_image().save_png("res://new_catalog.png")
	print("Rendered ",C.ALL.size()," model thumbnails")
	quit()
