extends SceneTree
const Climate=preload("res://climate.gd")
const Sim=preload("res://granular.gd")
const Eco=preload("res://ecology.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.legacy_access=true
	g.command(["Climate profile",3])
	assert(g.jar.season==3 and g.jar.climate.target==-3. and g.weather==2)
	var sim=g.sim
	for z in range(-8,9):
		for x in range(-8,9):
			var p=1200+x+z*Sim.N
			for y in range(4):sim.put(p+y*Sim.PLANE,4 if absi(x)<4 else 3)
	g.jar.env.temperature=-3.
	# Freeze without losing water, and allow snow precipitation on soil.
	var total=sim.count[4]
	for k in 30:Climate.physical(sim,g.jar,1.)
	assert(sim.count[Sim.ICE]>0 and sim.count[Sim.SNOW]>0)
	assert(sim.count[4]+sim.count[Sim.ICE]==total,"water/ice mass conserved")
	assert(Eco.root_ok("Pine","ddnn"),"snow leaves substrate beneath")
	var combined=sim.count[4]+sim.count[Sim.ICE]+sim.count[Sim.SNOW]
	g.command(["Climate profile",1])
	g.command(["Climate weather",0])
	g.jar.env.temperature=12.
	for k in 150:Climate.physical(sim,g.jar,1.)
	assert(sim.count[Sim.ICE]==0 and sim.count[Sim.SNOW]==0 and sim.count[4]==combined,"thaw conserves snow and ice")
	g.flush_sim()
	g.save()
	var g2=load("res://jar.tscn").instantiate()
	root.add_child(g2)
	await process_frame
	assert(g2.jar.climate.profile==1 and g2.sim.count[4]==combined,"climate save roundtrip")
	print("PASS: incubator settings, real freezing, snow accumulation, root substrate, thaw conservation and persistence")
	quit()
