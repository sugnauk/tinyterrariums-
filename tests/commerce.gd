extends SceneTree
const Eco=preload("res://ecology.gd")
const W=preload("res://workshop.gd")
const C=preload("res://commerce.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	assert(g.stock.Daisy==5)
	g.gold=20
	g.command(["Buy item","Daisy"])
	assert(g.stock.Daisy==6 and g.gold==19)
	g.command(["Buy item","Koi"])
	assert(not g.stock.has("Koi") and g.gold==19,"locked stock")
	for p in Eco.nearby(1200,5):g.jar.layers[p]="rrdddd"
	g.jar.layers[1199]+="1"
	g.load_sim()
	g.jar.items=[["Moss",1200,1.],["Daisy",1201,1.]]
	Eco.ensure(g.jar)
	g.jar.misted=true
	g.command(["Exhibit"])
	assert(g.jar.exhibited and g.jar.ever_exhibited)
	g.command(["Accept","meadow"])
	assert(g.contract.id=="meadow")
	C.advance(g.contract,g.jar,300.)
	assert(g.contract.held==300.)
	g.jar.health=50
	C.advance(g.contract,g.jar,60.)
	assert(g.contract.held==0.,"health stability required")
	g.jar.health=100
	C.advance(g.contract,g.jar,600.)
	var coins=g.gold
	g.command(["Claim commission"])
	assert(g.gold==coins+12 and g.reputation==1 and g.fulfilled.has("meadow"))
	g.command(["Claim commission"])
	assert(g.gold==coins+12,"cannot collect twice")
	var value=C.sale_price(g.jar)
	assert(value>5)
	g.command(["Sell"])
	assert(g.archive.size()==1 and g.jar.vacant and g.jar.items.is_empty() and g.jar.ever_exhibited and not g.jar.exhibited,"sale consumes ecosystem")
	g.command(["jar0"])
	assert(not g.jar.vacant and g.jar.items.is_empty())
	g.command(["jar1"])
	assert(g.slot==1 and g.stock.Lily==3 and g.tier==1,"stage kit")
	g.save()
	var g2=load("res://jar.tscn").instantiate()
	root.add_child(g2)
	await process_frame
	assert(g2.reputation==1 and g2.archive.size()==1 and g2.stock.Lily==3)
	print("PASS: stock purchase, tier gating, commissioning, continuous health, one-time reward, sale, replacement, unlocked kit and save")
	quit()
