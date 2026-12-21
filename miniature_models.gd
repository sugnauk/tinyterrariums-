extends RefCounted
## Original low-poly miniature silhouettes. Relative coordinates in jar units.
static func leaf(g,p:Vector3,s:float,c:String,angle:float=0.):
	g.shape(p,Vector3(s,.065*s/.18,s*.76),c,1,Vector3(0,angle,.12))
static func tree(g,p:Vector3,s:float,n:String):
	var pal=["234732","376944","6c9a50","a6c76c"]
	if n=="Birch":pal=["405c32","648d43","8cbf60","c0d97a"]
	elif n=="Dogwood":pal=["304c37","66884d","f5d8c9","fff0d7"]
	elif n=="Wisteria":pal=["435136","72669d","ab89cf","d5b4de"]
	elif n in ["Spruce","Cypress","Cedar"]:pal=["1c3d3c","2d5951","467f61","92b77b"]
	elif n=="Willow":pal=["345133","57793c","9bb65b","c4d77a"]
	var bark="e4d7b7" if n=="Birch" else "674432" if n=="Baobab" else "543b2b"
	var height=2.8 if n not in ["Bonsai","Baobab"] else 1.85 if n=="Bonsai" else 2.15
	var points=[Vector3.ZERO,Vector3(-.15,height*.28,.06),Vector3(.12,height*.59,-.04),Vector3(.24,height,.06)]
	if n=="Bonsai":points=[Vector3.ZERO,Vector3(-.34,.43,.13),Vector3(.12,1.14,.12),Vector3(.65,1.65,-.07)]
	for k in 3:
		var w=(.58 if n=="Baobab" else .27)*(1.-k*.23)
		g.branch(p+points[k]*s,p+points[k+1]*s,w*s,bark)
		if n=="Birch":
			for j in 4:
				var a=points[k].lerp(points[k+1],(j+.4)/4.)
				g.shape(p+(a+Vector3(0,0,w*.46))*s,Vector3(w*.76,.032,.017)*s,"534b40")
	for k in 5:
		var a=k*TAU/5
		g.branch(p+Vector3.UP*.15*s,p+Vector3(cos(a)*.37,0,sin(a)*.37)*s,.09*s,bark)
	if n=="Palm":
		for k in 9:
			var a=k*TAU/9
			var dir=Vector3(cos(a),0,sin(a))
			var base=points[3]
			for j in 8:
				var t=(j+1)/8.
				var q=base+dir*t*1.16+Vector3.UP*(sin(t*PI)*.26-t*.19)
				for sign in [-1,1]:
					var side=dir.rotated(Vector3.UP,sign*PI*.5)
					g.branch(p+q*s,p+(q+side*.26*(1.-t*.65)-Vector3.UP*.045)*s,.05*s,pal[(j+k)%4])
			g.branch(p+base*s,p+(base+dir*1.16-Vector3.UP*.19)*s,.045*s,"a8ba58")
		for k in 3:g.shape(p+(points[3]+Vector3(cos(k*2.1)*.15,-.16,sin(k*2.1)*.15))*s,Vector3.ONE*.19*s,"996438",1)
		return
	var conifer=n in ["Spruce","Cypress","Cedar"]
	var groups=18 if conifer else 12
	for k in groups:
		var a=k*2.399
		var d=Vector3(cos(a),0,sin(a))
		var r=(1.-float(k)/groups*.72)
		var base=Vector3(.15, height*(.43+float(k)/groups*.55),0)
		var width=.78*r if conifer else .80+sin(k*1.9)*.25
		if n=="Cypress":width*=.53
		if n=="Cedar":base.y=height*(.45+.18*floor(float(k)/5.));width*=1.32
		if n=="Bonsai":base=points[2 if k<6 else 3];width*=.76
		if n=="Baobab":base.y=height*.88; width*=1.18
		var center=base+d*width
		g.branch(p+(points[1] if k<groups/2 else points[2])*s,p+center*s,.075*s,bark)
		if n=="Willow":
			for j in 8:
				var q=center+Vector3(g.randf2(),.1,g.randf2())*.22
				for y in 6:
					var end=q+Vector3(d.x*y*.016,-.15*y,d.z*y*.016)
					leaf(g,p+end*s,.19*s,pal[(j+y)%4],a)
		else:
			for j in 29 if conifer else 41:
				var th=g.rng.randf()*TAU
				var radial=sqrt(g.rng.randf())
				var delta=Vector3(cos(th)*radial,.26*(1.-radial)+g.randf2()*.15,sin(th)*radial)*(.39 if conifer else .47)
				if n=="Cypress":delta.x*=.72;delta.z*=.72
				var tone=clampi(int(1.5+delta.y*5.+g.randf2()),0,3)
				var c=pal[tone]
				if n in ["Dogwood","Wisteria"] and j%6==0:c=pal[2+j%2]
				leaf(g,p+(center+delta)*s,g.rng.randf_range(.17,.29)*s,c,a)
static func petals(g,p:Vector3,s:float,c:String,count:int,center:String="e8bb54"):
	for k in count:
		var a=k*TAU/count
		g.shape(p+Vector3(cos(a)*.085,0,sin(a)*.085)*s,Vector3(.13,.045,.095)*s,c,1,Vector3(0,a,0))
	g.shape(p+Vector3.UP*.021*s,Vector3(.095,.043,.095)*s,center,1)
static func plant(g,p:Vector3,s:float,n:String,flowering:bool):
	if n in ["Succulent","Clover","Strawberry","Lotus","Water hyacinth"]:
		var aquatic=n in ["Lotus","Water hyacinth"]
		if aquatic:g.shape(p+Vector3.UP*.015,Vector3(.58,.032,.50)*s,"438954",2)
		for j in 7 if n!="Clover" else 4:
			var a=j*2.399
			var d=Vector3(cos(a),0,sin(a))
			var end=p+(d*.21+Vector3.UP*(.12 if aquatic else .18))*s
			if n=="Clover":
				g.branch(p,end,.026*s,"527d42")
				for k in 3:
					var b=k*TAU/3
					g.shape(end+Vector3(cos(b)*.054,.014,sin(b)*.054)*s,Vector3(.095,.028,.092)*s,"84b961",1)
			elif n=="Succulent":
				g.shape(p+(d*.12+Vector3.UP*.09)*s,Vector3(.16,.11,.30)*s,["4b806a","8ac095","badab0"][j%3],1,Vector3(.29,a,0))
				g.shape(p+(d*.06+Vector3.UP*.16)*s,Vector3(.10,.09,.17)*s,"c2d8a4",1,Vector3(.34,a,0))
			else:
				g.branch(p,end,.034*s,"4b793d")
				g.shape(end,Vector3(.19,.052,.145)*s,"6fab64",1,Vector3(0,a,0))
		if flowering and n=="Strawberry":
			for k in 4:g.shape(p+Vector3(cos(k*1.57)*.17,.08,sin(k*1.57)*.17)*s,Vector3(.105,.13,.105)*s,"d94948",1)
		if flowering and aquatic:
			var h=.26 if n=="Lotus" else .17
			g.branch(p,p+Vector3.UP*h*s,.035*s,"4a794d")
			petals(g,p+Vector3.UP*h*s,1.6*s,"eaa1c1" if n=="Lotus" else "9f8ada",8)
		return
	if n=="Bamboo":
		for j in 5:
			var start=p+Vector3(cos(j*2.4),0,sin(j*2.4))*.18*s
			var h=(.65+g.rng.randf()*.45)*s
			for k in 6:
				var q=start+Vector3.UP*(k+.5)*h/6.
				g.shape(q,Vector3(.065,h/6.,.065)*s,"75a356",2)
				g.shape(q+Vector3.UP*h/12.,Vector3(.084,.029,.084)*s,"afb873",2)
				if k>1:
					var d=Vector3(cos(k*2.+j),.12,sin(k*2.+j))*.22*s
					g.branch(q,q+d,.028*s,"547d43")
					for a in 3:leaf(g,q+d*(a+1)/3.,.12*s,"9ab964")
		return
	if n=="Button mushroom":
		for j in 6:
			var q=p+Vector3(cos(j*2.4),0,sin(j*2.4))*.21*s
			var h=(.12+g.rng.randf()*.15)*s
			g.branch(q,q+Vector3.UP*h,.061*s,"d8c9ab")
			g.shape(q+Vector3.UP*h,Vector3(.21,.12,.20)*s,"c7aa87",1)
			g.shape(q+Vector3.UP*(h+.045*s),Vector3(.14,.04,.14)*s,"e3cfad",1)
		return
	var cols={"Bluebell":"8d91d8","Poppy":"e0554c","Iris":"a18bd2","Orchid":"e9a6cf","Heather":"b87bb6","Daffodil":"f9d66b","Snowdrop":"eff6dd","Bracken":"85b759","Fescue":"b6bc66"}
	var color:String=cols.get(n,"cba077")
	for j in (8 if n in ["Bracken","Fescue","Heather"] else 4):
		var a=j*2.4
		var d=Vector3(cos(a),0,sin(a))
		var h=(.19+g.rng.randf()*.32)*s
		var end=p+d*.14*s+Vector3.UP*h
		g.branch(p,end,.026*s,"457647")
		if n in ["Bracken","Fescue","Iris","Daffodil"]:
			for k in 5:
				var q=p.lerp(end,(k+1)/5.)
				var lean=d.rotated(Vector3.UP,(1 if k%2 else -1)*1.4)
				g.branch(q,q+(lean*(.11-k*.013)+Vector3.UP*.06)*s,.028*s,color if n in ["Bracken","Fescue"] else "86b65a")
		else:
			for side in [-1,1]:g.shape(p+Vector3(d.x*.085,.09,d.z*.085)*s+Vector3(side*.04,0,0)*s,Vector3(.13,.041,.089)*s,"6eab52",1)
		if not flowering or n in ["Bracken","Fescue"]:continue
		if n in ["Bluebell","Snowdrop"]:
			g.branch(end,end+Vector3(d.x*.065,-.035,d.z*.065)*s,.021*s,"6a8d4c")
			g.shape(end+Vector3(d.x*.065,-.075,d.z*.065)*s,Vector3(.13,.16,.13)*s,color,1)
		elif n=="Heather":
			for k in 5:g.shape(end+Vector3.UP*(k*.033)*s,Vector3(.10,.055,.10)*s,["a674b0","d6a3ce"][k%2],1)
		elif n=="Iris":
			petals(g,end,1.1*s,color,3,"f6d28a")
			g.shape(end+Vector3.UP*.055*s,Vector3(.105,.14,.10)*s,"bdb2ea",1)
		elif n=="Daffodil":
			petals(g,end,s,color,6,"eea63e")
			g.shape(end+Vector3.UP*.06*s,Vector3(.093,.10,.093)*s,"ffc14e",2)
		else:petals(g,end,1.3*s,color,5 if n=="Orchid" else 6,"4b3132" if n=="Poppy" else "f1c67d")
static func animal(g,n:String):
	var fish=n in ["Betta","Loach","Shubunkin","Neon tetra","Minnow","Shrimp"]
	if fish:
		var c={"Betta":"a8437b","Loach":"94744c","Shubunkin":"eebca0","Neon tetra":"51c6db","Minnow":"bbd2b5","Shrimp":"f1ad76"}[n]
		var length=.41 if n=="Loach" else .26 if n in ["Shrimp","Neon tetra","Minnow"] else .36
		var width=.10 if n in ["Loach","Shrimp"] else .14
		g.shape(Vector3.ZERO,Vector3(length,.12,width),c,1)
		for j in 4:
			var x=-length*.4+j*length*.23
			g.shape(Vector3(x,.037,0),Vector3(.046,.05,width*.82),"e66045" if n in ["Neon tetra","Shubunkin"] else "ead4b0" if n=="Loach" else "be78ac" if n=="Betta" else c,1)
		for side in [-1,1]:
			g.shape(Vector3(length*.38,.023,side*width*.43),Vector3.ONE*.023,"20252d",1)
			g.shape(Vector3(-.03,-.015,side*.075),Vector3(.13,.018,.085),c,1)
			if n=="Betta":g.shape(Vector3(-.17,0,side*.075),Vector3(.21,.042,.14),"cb70ad",1)
			if n=="Shrimp":
				g.branch(Vector3(length*.4,.026,side*.03),Vector3(.23,.06,side*.09),.009,"f7d7a0")
		return
	if n in ["Dragonfly","Firefly"]:
		g.shape(Vector3.ZERO,Vector3(.28,.065,.075),"4f996c" if n=="Dragonfly" else "3c4b2c",1)
		g.shape(Vector3(.11,0,0),Vector3(.10,.092,.09),"66a78e" if n=="Dragonfly" else "393c2e",1)
		if n=="Firefly":g.shape(Vector3(-.12,0,0),Vector3(.10,.077,.085),"eefc83aa",1)
		for sign in [-1,1]:g.shape(Vector3(.14,.026,sign*.036),Vector3.ONE*.04,"231d2c",1)
		return
	var col={"Gecko":"8fc16a","Crab":"d46c49","Beetle":"305950","Hedgehog":"8c674e"}[n]
	var w=.34 if n!="Crab" else .27
	g.shape(Vector3(0,.09,0),Vector3(w,.16,.23),col,1)
	g.shape(Vector3(.17,.09,0),Vector3(.13,.12,.13),"cfbc8a" if n=="Hedgehog" else col,1)
	for side in [-1,1]:
		g.shape(Vector3(.20,.12,side*.061),Vector3.ONE*.035,"171c28")
		for k in 3:
			g.branch(Vector3(-.12+k*.11,.08,side*.08),Vector3(-.14+k*.11,.018,side*.19),.033,col)
		if n=="Crab":
			g.branch(Vector3(.12,.08,side*.10),Vector3(.23,.06,side*.22),.045,col)
			g.shape(Vector3(.25,.07,side*.24),Vector3(.13,.07,.12),"ae483b",1)
	if n=="Gecko":
		g.branch(Vector3(-.16,.08,0),Vector3(-.31,.046,.03),.06,"76a85f")
		g.branch(Vector3(-.31,.046,.03),Vector3(-.42,.02,.12),.032,"94b76c")
	if n=="Hedgehog":
		for k in 16:
			var a=k*2.4
			g.branch(Vector3(-.05+cos(a)*.11,.15,sin(a)*.085),Vector3(-.06+cos(a)*.16,.21+g.rng.randf()*.05,sin(a)*.13),.025,"b6a384")
	if n=="Beetle":g.shape(Vector3(-.015,.125,0),Vector3(.29,.12,.23),"44796b",1)
static func structure(g,p:Vector3,n:String):
	var wood="936240"
	var dark="593c32"
	if n=="Bench":
		for z in [-.13,.13]:
			for x in [-.26,.26]:g.shape(p+Vector3(x,.10,z),Vector3(.055,.21,.055),dark)
		for k in 3:g.shape(p+Vector3(0,.22,(k-1)*.09),Vector3(.65,.04,.075),wood)
		for k in 2:g.shape(p+Vector3(0,.33+k*.07,-.13),Vector3(.65,.055,.035),"c18c5b")
	elif n=="Barrel":
		g.shape(p+Vector3.UP*.19,Vector3(.28,.38,.28),wood,2)
		for y in [.07,.30]:g.shape(p+Vector3.UP*y,Vector3(.30,.045,.30),dark,2)
		g.shape(p+Vector3.UP*.39,Vector3(.25,.035,.25),"d5a46d",2)
	elif n=="Fence":
		for x in [-.27,0,.27]:g.shape(p+Vector3(x,.22,0),Vector3(.065,.45,.075),wood)
		for y in [.13,.32]:g.shape(p+Vector3(0,y,0),Vector3(.73,.055,.052),dark)
	elif n=="Log":
		g.branch(p+Vector3(-.28,.10,-.05),p+Vector3(.28,.10,.05),.19,dark)
		for x in [-.28,.28]:g.shape(p+Vector3(x,.10,0),Vector3(.035,.17,.17),"cba475",1)
		for k in 5:g.shape(p+Vector3(-.18+k*.09,.19,.02),Vector3(.10,.046,.08),"759c47",1)
	elif n=="Signpost":
		g.shape(p+Vector3.UP*.31,Vector3(.075,.62,.075),dark)
		g.shape(p+Vector3.UP*.61,Vector3(.41,.19,.052),wood)
		for k in 2:g.shape(p+Vector3(-.01,.59+k*.055,.034),Vector3(.29,.021,.012),"efd19c")
	elif n=="Stone arch":
		for x in [-.36,.36]:
			for y in 5:g.shape(p+Vector3(x,.105+y*.19,0),Vector3(.27,.185,.32),["8a8a80","a5a295","777d78"][y%3],1)
		for k in 9:
			var a=k*PI/8
			g.shape(p+Vector3(cos(a)*.37,.88+sin(a)*.36,0),Vector3(.22,.23,.32),"8d968c",0,Vector3(0,0,a))
	elif n=="Waterwheel":
		for x in [-.36,.36]:g.shape(p+Vector3(x,.45,0),Vector3(.09,.90,.09),dark)
		for k in 12:
			var a=k*TAU/12
			var q=p+Vector3(cos(a)*.38,.51+sin(a)*.38,.15)
			g.branch(p+Vector3(0,.51,.15),q,.049,wood)
			g.shape(q,Vector3(.17,.078,.28),"b18155",0,Vector3(0,0,a))
		g.shape(p+Vector3(0,.51,.12),Vector3(.15,.15,.36),dark,1)
	elif n=="Gazebo" or n=="Greenhouse":
		var glass=n=="Greenhouse"
		for x in [-.53,.53]:
			for z in [-.43,.43]:g.shape(p+Vector3(x,.48,z),Vector3(.064,.92,.064),"89a99a" if glass else wood)
		for y in [.09,.88]:
			for z in [-.43,.43]:g.shape(p+Vector3(0,y,z),Vector3(1.16,.075,.07),dark if not glass else "86b9a5")
		for k in 6:
			var r=.63-k*.075
			for side in [-1,1]:
				g.shape(p+Vector3(side*r,.9+k*.075,0),Vector3(.13,.09,1.02),"b3d7bd" if glass else "9d553e")
		if glass:
			for z in [-.43,.43]:
				for x in [-.36,0,.36]:
					g.shape(p+Vector3(x,.48,z),Vector3(.033,.83,.043),"b4d8cf")
					g.shape(p+Vector3(x+.085,.58,z),Vector3(.047,.55,.024),"b8dcd1aa")
		return
	else:
		var stone=n=="Stone cottage"
		var pagoda=n=="Pagoda"
		var tall=n=="Alpine chalet"
		var h=.75 if not tall else .95
		g.shape(p+Vector3.UP*h*.5,Vector3(1.25,h,.91),"766f64" if stone else wood)
		for y in 7:
			for x in 6:
				g.shape(p+Vector3(-.53+x*.205,.067+y*.101,.468),Vector3(.195,.096,.047),["99948b","b3a697","817d76"][x%3] if stone else ["b17b4d","ce9464","98653f"][x%3])
		for y in 8:
			var w=.72-y*.078
			for side in [-1,1]:g.shape(p+Vector3(side*w,h+y*(.15 if tall else .09),0),Vector3(.22,.11,1.14),"46596b" if tall else "8d4a3b")
		if pagoda:
			for layer in 2:
				for k in 5:g.shape(p+Vector3.UP*(1.35+layer*.37+k*.055),Vector3(1.1-layer*.24-k*.13,.065,1.0-layer*.22-k*.10),"a94f3c")
				g.shape(p+Vector3.UP*(1.58+layer*.37),Vector3(.37,.30,.37),"d6ae80")
		g.shape(p+Vector3(-.24,.29,.49),Vector3(.24,.53,.05),dark)
		g.shape(p+Vector3(.30,.46,.50),Vector3(.28,.27,.035),"ffd481aa")
		for x in [.15,.30,.45]:g.shape(p+Vector3(x,.46,.53),Vector3(.029,.29,.029),dark)
