extends SceneTree
const A=preload("res://architecture.gd")
const Sim=preload("res://granular.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.legacy_access=true
	g.stock.Cabin=2
	var sim=g.sim
	assert(not A.support(sim,1200,"Cabin",0).ok,"empty ground cannot support building")
	for z in range(-9,10):
		for x in range(-9,10):
			for y in 4:sim.put(1200+x+z*Sim.N+y*Sim.PLANE,5)
	g.flush_sim()
	assert(A.support(sim,1200,"Cabin",0).ok,"level dry foundation")
	g.prepare_build(1200,"Cabin",0)
	assert(g.pending_build.plan.ok and g.jar.items.is_empty(),"preview not placed")
	g.command(["Rotate build"])
	assert(g.pending_build.turn==1)
	g.command(["Lower build"])
	assert(g.jar.items.size()==1 and g.stock.Cabin==1)
	g.rebuild()
	var item=g.jar.items[0]
	for y in 4:
		for z in range(-9,10):
			for x in range(-9,10):sim.put(1200+x+z*Sim.N+y*Sim.PLANE,0)
	for k in 90:A.tick(item,sim,1.)
	assert(item[3].structure.collapsed,"unsupported structure collapses")
	for z in range(-3,4):
		for x in range(-9,10):
			for y in 3:sim.put(1200+x+z*Sim.N+y*Sim.PLANE,5 if absi(x)>=5 else 4)
	assert(A.support(sim,1200,"Bridge",0).ok,"bridge between actual banks")
	assert(not A.support(sim,1200,"Bridge",1).ok,"rotated bridge lacks dry banks")
	print("PASS: footprint support, crane preview, rotation, finite stock, collapse and bridge bank validation")
	quit()
