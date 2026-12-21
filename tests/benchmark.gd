extends SceneTree
## CPU-only reproducible benchmark; not a substitute for physical GPU testing.
func _initialize():call_deferred("run")
func run():
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var sim=g.sim
	var center=g.index(Vector3.ZERO)
	for k in 100:sim.batch(center,1,8,100,47)
	for k in 60:sim.batch(center+7,4,7,100,49)
	var p=[]
	var m=[]
	var peak=0
	for t in 90:
		sim.tick(3500)
		g.flush_sim()
		g.terrain.flush(4)
		p.append(sim.time_us)
		m.append(g.terrain.build_us)
		peak=max(peak,sim.active.size())
	p.sort()
	m.sort()
	print("CPU benchmark: ",sim.units()," cells; peak active ",peak,"; physics p50/p95 ms ",p[45]/1000.," / ",p[85]/1000.,"; mesh p50/p95 ms ",m[45]/1000.," / ",m[85]/1000.)
	quit()
