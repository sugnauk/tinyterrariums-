extends SceneTree
func _initialize():call_deferred("run")
func run():
	var old=[]
	for i in 4:
		var layers=[]
		layers.resize(2401)
		layers.fill("")
		var j={"layers":layers,"items":[],"health":100.,"age":0.,"wet":60.,"unlocked":i<2,"coins":0.,"stamp":Time.get_unix_time_from_system()}
		old.append(j)
	old[0].layers[1200]="rrddd"
	old[0].items=[["Maple",1200,.25]]
	var f=FileAccess.open("user://jars2.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"jars":old,"gold":17,"slot":0,"used":true,"completed":true,"boost":0,"boost_slot":0,"rate":5,"migrants":false}))
	f.close()
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	assert(g.sim.units()==5 and g.gold==17 and g.jar.items[0][0]=="Maple")
	g.save()
	assert(FileAccess.file_exists("user://jars3.json"))
	assert(FileAccess.file_exists("user://jars2.json"))
	print("PASS: v2 terrain, vegetation and coins preserved during v3 migration")
	quit()
