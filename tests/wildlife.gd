extends SceneTree
const Wild=preload("res://wildlife.gd")
const Sim=preload("res://granular.gd")
const Eco=preload("res://ecology.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var sim=g.sim
	var center=1200
	# Two basins separated by an impermeable wall.
	for z in range(-5,6):
		for x in range(-8,9):
			var p=center+x+z*Sim.N
			for h in range(5):
				sim.put(p+h*Sim.PLANE,5 if x==0 else 4)
	var start=Wild.water_at(sim,center-4)
	var other=Wild.water_at(sim,center+4)
	assert(start>=0 and other>=0)
	assert(not Wild.within_same_pond(sim,start,other))
	for seed in 8:
		var path=Wild.route(sim,start,true,seed)
		assert(path.size()>1)
		var last=start
		for cell in path:
			assert(Wild.wet(sim,cell) and cell in Wild.neighbours(sim,last,true),"fish route is physically connected")
			assert(cell%Sim.PLANE%Sim.N<24,"fish cannot cross wall")
			last=cell
	g.flush_sim()
	g.jar.items=[["Koi",center-4,1.],["Koi",center-6,1.]]
	Eco.ensure(g.jar)
	g.rebuild()
	assert(g.fish.size()==2)
	var actor=g.fish[0].body
	var initial=actor.position
	for k in 160:
		g.time+=.05
		g.animate_animals(.05)
	assert(actor.position.distance_to(initial)>.05,"autonomous swimming")
	assert(g.fish[0].cell%Sim.PLANE%Sim.N<24,"physical swimmer stays in first pond")
	var cell=g.fish[0].cell
	g.rebuild()
	assert(g.fish[0].body==actor and g.fish[0].cell==cell,"terrain rebuild preserves actor")
	g.fish[0].item[3].hunger=10.
	g.food_points.append({"cell":cell,"time":g.time+40.})
	g.animate_animals(.02)
	assert(g.fish[0].item[3].hunger>10.,"food is consumed near swimmer")
	for a in g.jar.items:
		a[3].age=86401.
		a[3].hunger=100.
		a[3].health=100.
	g.jar.health=100.
	g.jar.env.oxygen=100.
	g.jar.env.quality=100.
	var babies=Wild.breed(g.jar,sim)
	assert(babies.size()==1 and babies[0][3].juvenile,"healthy pair breeds")
	assert(Wild.breed(g.jar,sim).is_empty(),"breeding cooldown")
	g.jar.items.append_array(babies)
	g.rebuild()
	assert(g.fish.size()==3)
	g.record_discovery("Koi offspring")
	g.save()
	assert(g.discoveries.has("Koi offspring"))
	print("PASS: connected water paths, disconnected pond barriers, autonomous swimming, rebuild continuity, feeding, breeding, journal")
	quit()
