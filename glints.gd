extends Node2D
var game
func _draw():
	var cam=game.cam
	var right=cam.global_basis.x
	var front=Vector3(sin(game.angle),0,cos(game.angle))
	var pitch=game.pitch
	var r=3.03
	var bottom=cam.unproject_position(Vector3.UP*.17)
	var top=cam.unproject_position(Vector3.UP*5.92)
	var w=cam.unproject_position(right*r).x-180
	var fade=.28 if game.mode!="View" else 1.
	var bright=Color("dcfcff",.84)
	for side in [-1,1]:
		for k in 12:
			var x=round((w-k)*side)+180
			var c=Color("9feaff",(.62 if k<2 else .27 if k<5 else .115)*(1.-sin(pitch)*.62)*fade)
			draw_line(Vector2(x,top.y),Vector2(x,bottom.y),c,1)
		for k in [7,11,18]:
			var x=180+(w-k)*side
			var bias=side*14+k*.8
			for segment in [[.21,.44],[.46,.49],[.7,.83]]:
				var a=lerp(top.y,bottom.y,segment[0])+bias
				var b=lerp(top.y,bottom.y,segment[1])+bias
				if pitch<.81:draw_rect(Rect2(x,a,2 if k==7 else 1,b-a),Color("f2ffff",(.68 if k==7 else .34)*fade))
		for h in [.11,.62]:
			var p=Vector2(round(180+side*(w-6)),round(lerp(top.y,bottom.y,h)))
			for k in 7:draw_circle(p,10-k,Color("aeeaff",.055))
			draw_line(p-Vector2(4,0),p+Vector2(4,0),bright,1)
			draw_line(p-Vector2(0,7),p+Vector2(0,7),bright,1)
	for o in [top,bottom]:
		for i in 150:
			var t=i*PI/150.
			var q=t+PI/150.
			var c=Color("d6ffff",.56+.37*cos(t*5)) if o==top else Color("affaff",.42)
			draw_line(o+Vector2(cos(t),sin(t)*sin(pitch))*w,o+Vector2(cos(q),sin(q)*sin(pitch))*w,c,1)
	atmosphere()
	crane()
	package()
	if not game.lid.visible or game.lid_pos>.05:return
	var last
	for k in 101:
		var a=k*PI/100.
		var h=5.95-.22*abs(sin(a*6))
		var p=cam.unproject_position(right*(3.055*cos(a))+front*(3.055*sin(a))+Vector3.UP*h)
		if last:draw_line(last,p,Color("663731"),1)
		last=p
		if k%4==2:
			for j in 6:draw_circle(p,9-j,Color("ffae39",.072))
			draw_rect(Rect2(p-Vector2(1,1),Vector2(3,4)),Color("ffef9c"))
func package():
	if not game.mode in game.MATERIAL_TO_ID:return
	if game.pressed==false:return
	var mat=game.MATERIAL_TO_ID[game.mode]
	if not game.opened.has(game.mode):return
	var p=game.point
	if game.last_hit>=0:
		var center=game.pos(game.last_hit)+Vector3.UP*(.18+.082*mini(60,maxi(42,game.sim.tops[game.last_hit]+12)))
		p=game.cam.unproject_position(center)
		var aim=game.cam.unproject_position(game.pos(game.last_hit)+Vector3.UP*game.height(game.last_hit))
		draw_arc(aim,12,0,TAU,32,Color("ffdf8e",.7),1)
	var a=Vector2(clamp(p.x-10,16,320),clamp(p.y-27,60,485))
	draw_set_transform(a,-.61)
	if mat==4:
		draw_arc(Vector2(15,-2),12,-1.8,1.8,18,Color("193d48"),5)
		draw_arc(Vector2(15,-2),12,-1.8,1.8,18,Color("83bac2"),2)
		draw_colored_polygon(PackedVector2Array([Vector2(-15,-18),Vector2(-7,-22),Vector2(8,-22),Vector2(18,-12),Vector2(17,21),Vector2(-16,21),Vector2(-21,-9),Vector2(-30,-18),Vector2(-30,-24)]),Color("335e70"))
		draw_colored_polygon(PackedVector2Array([Vector2(-14,-14),Vector2(12,-14),Vector2(14,17),Vector2(-14,17)]),Color("7cb6bd"))
		draw_rect(Rect2(-11,3,24,13),Color("4994aa"))
		draw_rect(Rect2(-10,-12,3,26),Color("c8e6db"))
		draw_line(Vector2(-25,-20),Vector2(-14,-15),Color("b5d8cc"),2)
		draw_set_transform(Vector2.ZERO)
		return
	var color=Color("c9a16c")
	var pts=PackedVector2Array([Vector2(-21,-28),Vector2(15,-28),Vector2(21,-14),Vector2(19,20),Vector2(-16,22),Vector2(-22,8)])
	draw_colored_polygon(pts,Color("382a31"))
	draw_colored_polygon(PackedVector2Array([Vector2(-19,-25),Vector2(13,-25),Vector2(19,-14),Vector2(17,17),Vector2(-15,19),Vector2(-19,7)]),color)
	draw_rect(Rect2(-15,-8,30,19),Color("e6d7aa"))
	draw_rect(Rect2(-15,-7,30,3),Color(game.Sim.COLORS[mat]))
	draw_rect(Rect2(-13,1,26,3),Color("684d40"))
	for i in 5:
		draw_rect(Rect2(-15+6*i,-24,4,5),Color("3d2a26"))
	draw_set_transform(Vector2.ZERO)

func atmosphere():
	for p in game.effects:
		for k in 7:
			var t=fmod(float(k)/7.+game.time*.34,1.)
			var at=p+Vector3(t*.23+sin(t*5.+game.time)*.10,t*.94,0)
			var q=game.cam.unproject_position(at).snapped(Vector2.ONE)
			var r=1+int(t*3.)
			var alpha=(1.-t)*.52
			for x in range(-r,r+1):
				for y in range(-r,r+1):
					if x*x+y*y>r*r or (x+y+int(game.time*7.))%4==0:continue
					draw_rect(Rect2(q+Vector2(x,y),Vector2.ONE),Color(.88,.83,.78,alpha))
	for p in game.fires:
		var q=game.cam.unproject_position(p).snapped(Vector2.ONE)
		for k in 8:
			var t=fmod(float(k)/8.+game.time*.95,1.)
			var at=q+Vector2(sin(k*4.+game.time*7.)*(1.+t),-t*11.)
			var c=Color("fff1a4") if t<.28 else Color("ffb44f") if t<.6 else Color("cf5633",1.-t)
			draw_rect(Rect2(at.snapped(Vector2.ONE),Vector2(2,2)),c)
func crane():
	if game.pending_build.is_empty():return
	var b=game.pending_build
	var p=game.pos(b.cell)+Vector3.UP*(.18+float(b.plan.height)*.082)
	var half=game.Architecture.size(b.kind)
	var corners=[]
	for d in [Vector2(-half.x,-half.y),Vector2(half.x,-half.y),Vector2(half.x,half.y),Vector2(-half.x,half.y)]:
		d=d.rotated(float(b.turn)*PI*.5)*.12
		corners.append(game.cam.unproject_position(p+Vector3(d.x,.02,d.y)).snapped(Vector2.ONE))
	var c=Color("d5ebb1") if b.plan.ok else Color("fb8674")
	for k in 4:draw_line(corners[k],corners[(k+1)%4],c,1)
	var hook=game.cam.unproject_position(p+Vector3.UP*2.3).snapped(Vector2.ONE)
	var top=Vector2(hook.x,70)
	draw_line(top,hook,Color("d4b48d"),1)
	draw_rect(Rect2(hook-Vector2(3,2),Vector2(7,5)),Color("e1bb75"))
	draw_line(hook+Vector2(0,3),hook+Vector2(0,8),Color("5b4036"),2)
