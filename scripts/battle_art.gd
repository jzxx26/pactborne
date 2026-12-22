extends RefCounted
## Original articulated combat rigs and short-lived, deterministic effects.
## All poses consume simulation state; never determine damage or collision.
const Art = preload("res://scripts/art.gd")
const INK = Color("#101c25")
const LEATHER = Color("#655044")
const STEEL = Color("#bacbc9")
const GOLD = Color("#dec18a")
const COAT = Color("#416c6a")
const SHADOW = Color("#263e47")
const FIRE = Color("#ff9b52")
const MINT = Color("#8ee6df")

static func limb(c: CanvasItem, a: Vector2, b: Vector2, col: Color, width: float) -> void:
	Art.line(c,a,b,INK,width+3)
	Art.line(c,a,b,col,width)
	c.draw_circle(b,width*.46,col)

static func sword(c: CanvasItem, hand: Vector2, angle: float) -> void:
	var along = Vector2.from_angle(angle)
	var across = along.orthogonal()
	var guard = hand + along*12
	var shoulder = guard + along*5
	var tip = guard + along*77
	Art.line(c,hand-along*10,guard,INK,10)
	Art.poly(c,[shoulder-across*7,shoulder+across*7,tip-along*8+across*3,tip,tip-along*9-across*3],STEEL)
	Art.poly(c,[shoulder,shoulder+across*7,tip-along*8+across*3,tip],Color("#6f939e"))
	Art.line(c,guard-across*13,guard+across*13,GOLD,5)
	Art.line(c,hand-along*10-across*3,hand-along*10+across*3,GOLD,5)

static func slash(c: CanvasItem, center: Vector2, a: float, b: float, alpha: float) -> void:
	var col = Color(1.0,.89,.64,alpha)
	var points: Array = []
	for i in range(17):
		var u = float(i)/16.0
		var v = lerpf(a,b,u)
		points.append(center+Vector2.from_angle(v)*(99.0+sin(u*PI)*12.0))
	for i in range(16,-1,-1):
		var u = float(i)/16.0
		var v = lerpf(a,b,u)
		points.append(center+Vector2.from_angle(v)*(93.0-sin(u*PI)*22.0))
	Art.poly(c,points,col)
	c.draw_arc(center,104.0,a,b,24,Color(1,.96,.82,alpha*.9),2.5,true)

static func hero(c:CanvasItem, p:Vector2, d, t:float, end_time:float) -> void:
	var f: float = d.direction()
	var bob: float = sin(t*4.0)*1.5
	var stride: float = sin(d.player_stride) if d.player_moving else 0.0
	var stride_b: float = cos(d.player_stride) if d.player_moving else 0.0
	var hip = Vector2(0,-49+bob-absf(stride)*3)
	var shoulder = Vector2(9,-91+bob-absf(stride)*3)
	var rear_foot = Vector2(-24+stride*25,-maxf(0.0,stride_b)*13)
	var front_foot = Vector2(27-stride*25,-maxf(0.0,-stride_b)*13)
	var hand = Vector2(38,-77+bob)
	var offhand = Vector2(-11,-60+bob)
	var blade_angle = -0.86
	var tilt: float = 0.0
	var spin: float = 0.0
	var trail_a: float = 0.0
	var trail_b: float = 0.0
	var trail_alpha: float = 0.0
	var roll_progress: float = clampf((.38-d.evade)/.38,0,1)
	var down: bool = d.result == -1 and d.hp <= 0
	if down:
		tilt = -smoothstep(0.0,.46,end_time)*1.34
		hip.y += 25*smoothstep(0.0,.45,end_time)
		shoulder.y += 20*smoothstep(0.0,.45,end_time)
	elif d.evade > 0:
		f=d.dodge_face
		var squash: float = sin(roll_progress*PI)
		hip = hip.lerp(Vector2(0,-34),squash)
		shoulder = shoulder.lerp(Vector2(12,-50),squash)
		hand = hand.lerp(Vector2(6,-29),squash)
		offhand = offhand.lerp(Vector2(22,-24),squash)
		rear_foot = rear_foot.lerp(Vector2(-9,-18),squash)
		front_foot = front_foot.lerp(Vector2(18,-15),squash)
		spin = TAU*smoothstep(.03,.83,roll_progress)*f
		# Foot streaks indicate motion without moving the hitbox.
		for i in range(3):
			var ghost_x: float = lerpf(d.dodge_origin,p.x,float(i+1)/4.0)
			c.draw_line(Vector2(ghost_x,539-i*5),Vector2(ghost_x-f*(38+i*10),539-i*5),Color(.83,.94,.88,.32*(1-roll_progress)),3-i*.6,true)
	elif d.swing > 0:
		var elapsed:float = .38-d.swing
		var alternate: bool = d.strike_index%2==0
		var wind_angle:float = -2.3 if not alternate else 2.45
		var impact_angle:float = .65 if not alternate else -.58
		if elapsed < .13:
			var prep:float = smoothstep(0.0,.13,elapsed)
			hip.x -= 13*prep
			shoulder.x -= 17*prep
			hand = hand.lerp(Vector2(-6,-102) if not alternate else Vector2(4,-54),prep)
			blade_angle=lerp_angle(blade_angle,wind_angle,prep)
		elif elapsed < .25:
			# The slash crosses its contact pose exactly near the model's
			# .19-second hit, then follows through rather than snapping.
			var sweep:float = smoothstep(.13,.25,elapsed)
			hip.x += lerpf(-13,15,sweep)
			shoulder.x += lerpf(-17,25,sweep)
			hand=(Vector2(-6,-102) if not alternate else Vector2(4,-54)).lerp(Vector2(64,-68 if not alternate else -98),sweep)
			blade_angle=lerpf(wind_angle,impact_angle,sweep)
			trail_a=minf(wind_angle,blade_angle)
			trail_b=maxf(wind_angle,blade_angle)
			trail_alpha=.74*sweep
			front_foot.x += 16*sweep
		else:
			var follow:float = smoothstep(.25,.38,elapsed)
			hip.x += 15*(1-follow)
			shoulder.x += 25*(1-follow)
			hand = Vector2(64,-68 if not alternate else -98).lerp(hand,follow)
			blade_angle = lerp_angle(impact_angle,-.86,follow)
			trail_a=minf(wind_angle,impact_angle)
			trail_b=maxf(wind_angle,impact_angle)
			trail_alpha=(1-follow)*.74
			front_foot.x += 16*(1-follow)
	elif d.guard:
		hip += Vector2(-9,6)
		shoulder += Vector2(-2,8)
		hand=Vector2(37,-86)
		offhand=Vector2(26,-80)
		blade_angle=-1.48
	elif d.hit_flash>0:
		var recoil:float = sin(clampf(d.hit_flash/.25,0,1)*PI*.5)
		hip.x -= recoil*8
		shoulder.x -= recoil*23
		tilt=-.19*recoil*f
		hand.x -= recoil*13
	elif d.result==1:
		var lift:float = smoothstep(0.0,.55,end_time)
		hand=hand.lerp(Vector2(20,-116),lift)
		blade_angle=lerp_angle(blade_angle,-1.62,lift)
	var center = p+Vector2(0,-34)
	# Rotate around hips for the roll while preserving the ground anchor.
	c.draw_set_transform(center,spin+tilt,Vector2(f,1))
	var offset=Vector2(0,34)
	hip+=offset; shoulder+=offset; hand+=offset; offhand+=offset
	rear_foot+=offset; front_foot+=offset
	var rear_knee:Vector2 = (hip+rear_foot)*.5+Vector2(-12,-4)
	var front_knee:Vector2 = (hip+front_foot)*.5+Vector2(9,-3)
	var armor:Color = COAT.lerp(Color("#e0bd9f"),.45 if d.hit_flash>0 else 0.0)
	var head = shoulder+Vector2(2,-24)
	# Shadowed far limbs, long coat and scarf; full articulated joints.
	limb(c,hip+Vector2(-7,0),rear_knee,SHADOW,14)
	limb(c,rear_knee,rear_foot,SHADOW,12)
	Art.line(c,rear_foot+Vector2(-7,-2),rear_foot+Vector2(9,-2),INK,9)
	var cape_tail = hip+Vector2(-24-stride*9,13)
	Art.poly(c,[shoulder+Vector2(-14,-3),shoulder+Vector2(4,-6),hip+Vector2(-5,4),cape_tail+Vector2(-12,15),cape_tail],SHADOW)
	Art.poly(c,[shoulder+Vector2(-19,-2),shoulder+Vector2(13,-4),hip+Vector2(16,1),hip+Vector2(-13,5)],armor)
	Art.poly(c,[shoulder+Vector2(-19,-2),shoulder+Vector2(-7,-2),hip+Vector2(-4,4),hip+Vector2(-13,5)],Color("#2c4c51"))
	Art.line(c,hip+Vector2(-13,-1),hip+Vector2(15,-3),LEATHER,7)
	c.draw_rect(Rect2(hip+Vector2(1,-4),Vector2(7,7)),GOLD)
	limb(c,hip+Vector2(7,1),front_knee,Color("#324b51"),15)
	limb(c,front_knee,front_foot,SHADOW,13)
	Art.line(c,front_foot+Vector2(-7,-2),front_foot+Vector2(12,-2),INK,10)
	limb(c,shoulder+Vector2(-11,5),(shoulder+offhand)*.5+Vector2(-13,3),SHADOW,11)
	limb(c,(shoulder+offhand)*.5+Vector2(-13,3),offhand,LEATHER,10)
	c.draw_circle(head,14,INK)
	c.draw_circle(head+Vector2(2,1),11,Color("#d1ae8c"))
	Art.poly(c,[head+Vector2(-15,2),head+Vector2(-14,-10),head+Vector2(-7,-17),head+Vector2(10,-15),head+Vector2(15,-5),head+Vector2(7,-7),head+Vector2(-6,4)],Color("#172d36"))
	Art.line(c,head+Vector2(6,-1),head+Vector2(10,-1),INK,2.5)
	Art.poly(c,[shoulder+Vector2(-6,-11),shoulder+Vector2(13,-9),shoulder+Vector2(12,-2),shoulder+Vector2(-12,-1)],Color("#b2845b"))
	var scarf = shoulder+Vector2(-15,-8)
	Art.poly(c,[scarf,scarf+Vector2(-29-stride*7,-5+sin(t*7)*3),scarf+Vector2(-37-stride*6,4+sin(t*7)*4),scarf+Vector2(3,6)],Color("#92663f"))
	var elbow = (shoulder+hand)*.5+Vector2(3,9)
	limb(c,shoulder+Vector2(5,5),elbow,armor,13)
	limb(c,elbow,hand,LEATHER,11)
	c.draw_circle(hand,6,Color("#be9677"))
	sword(c,hand,blade_angle)
	if trail_alpha>.015 and absf(trail_a-trail_b)>.04: slash(c,shoulder+Vector2(4,18),trail_a,trail_b,trail_alpha)
	if d.guard and d.evade<=0 and not down:
		c.draw_arc(shoulder+Vector2(36,25),50,-1.35,1.35,22,Color(.35,.85,.88,.17),9,true)
		c.draw_arc(shoulder+Vector2(36,25),51,-1.35,1.35,22,Color(.6,.92,.94,.8),2,true)
	c.draw_set_transform(Vector2.ZERO)

static func beast(c:CanvasItem,p:Vector2,d,t:float,end_time:float) -> void:
	var face:float = -d.direction()
	var boss:bool=d.kind=="Ember Sentinel"
	var training:bool=d.kind=="Training"
	var scale_size:float = 1.30 if boss else .89
	var color = Color("#584448") if boss else Color("#3a5750")
	var armor = Color("#9b6c54") if boss else Color("#7d9c73")
	if d.kind=="Cinderback":
		color=Color("#684839")
		armor=Color("#c48852")
	var step:float=sin(d.enemy_stride) if d.enemy_moving else 0.0
	var lift:float=cos(d.enemy_stride) if d.enemy_moving else 0.0
	if training:
		color=Color("#766046")
		armor=Color("#b99a67")
	var prep:float=0.0
	var lunge:float=0.0
	var crouch:float=sin(t*4.0)*2
	if d.warning>0:
		var duration:float=1.04 if d.heavy else (.63 if boss else .82)
		prep=smoothstep(0.0,1.0,1-d.warning/duration)
		crouch=(16 if d.heavy else 9)*prep
	elif d.enemy_impact>0:
		face=d.impact_face
		lunge=sin(clampf(d.enemy_impact/.32,0,1)*PI*.7)
		crouch=-10*lunge
	elif d.recovering>0:
		crouch=9*minf(1.0,d.recovering*2)
	if d.enemy_flash>0:
		color=color.lerp(Color("#f4dac1"),.62)
		armor=armor.lerp(Color("#f4dac1"),.45)
	var collapse:float=smoothstep(0.0,.52,end_time) if d.result==1 else 0.0
	var shift:float= -prep*13 + lunge*(33 if d.impact_heavy else 22)
	shift-=12*minf(1.0,d.enemy_flash/.18)
	p+=Vector2(face*shift,collapse*37+crouch*.18)
	c.draw_set_transform(p,face*collapse*.25,Vector2(face*scale_size,scale_size*(1-collapse*.34)))
	# Segmented legs: stride, planted paws and heavy wind-up foreleg lift.
	for i in range(4):
		var x:float=[-49.0,-19.0,26.0,54.0][i]
		var phase:float=step*(1 if i%2==0 else -1)
		var paw=Vector2(x+phase*17,-maxf(0.0,lift*(1 if i%2==0 else -1))*10)
		if i>=2 and d.heavy and d.warning>0: paw.y-=prep*22
		var joint=Vector2(x+phase*8,-28+crouch*.25)
		limb(c,Vector2(x,-53+crouch),joint,color.darkened(.24 if i%2==0 else .05),18)
		limb(c,joint,paw,color,17)
		Art.line(c,paw+Vector2(-8,-2),paw+Vector2(11,-2),INK,8)
	var back=Vector2(-53,-82+crouch)
	var neck=Vector2(37,-84+crouch-prep*(16 if d.heavy else 0))
	Art.poly(c,[back+Vector2(-10,29),back+Vector2(-19,-9),Vector2(-21,-115+crouch),Vector2(21,-110+crouch),neck+Vector2(12,4),Vector2(65,-40+crouch),Vector2(35,-24+crouch),Vector2(-49,-25+crouch)],color)
	# Armor plates have their own highlights and an irregular outline.
	for i in range(4):
		var q=Vector2(-49+i*23,-92+crouch+absf(i-1.3)*5)
		var top=q+Vector2(-9,-26-(12 if boss else 0)-i%2*8)
		Art.poly(c,[q+Vector2(-15,9),top,q+Vector2(17,-8),q+Vector2(10,15)],armor.darkened(i*.035))
		Art.line(c,top,q+Vector2(17,-8),armor.lightened(.18),2.5)
	var muzzle=neck+Vector2(46+lunge*7,11+prep*7)
	Art.poly(c,[neck+Vector2(-12,-14),neck+Vector2(22,-24),muzzle+Vector2(8,-8),muzzle+Vector2(0,16),neck+Vector2(6,23),neck+Vector2(-11,11)],color)
	Art.poly(c,[neck+Vector2(14,-17),neck+Vector2(20,-54),neck+Vector2(29,-19)],armor)
	Art.line(c,muzzle+Vector2(-18,8),muzzle+Vector2(3,4),INK,3)
	var eye=neck+Vector2(28,-9)
	var eye_color=Color("#ff8055") if boss else Color("#d0e7b2")
	if d.warning>0: c.draw_circle(eye,12,Color(1,.28,.14,.25+.22*prep))
	c.draw_circle(eye,4.5,eye_color)
	c.draw_circle(eye+Vector2(1,-1),1.6,INK)
	if d.warning>0 and d.heavy:
		for i in range(6):
			var theta=float(i)*TAU/6.0+t*2.0
			c.draw_circle(neck+Vector2.from_angle(theta)*(26+prep*12),2.5,Color(1,.40,.22,.5+.4*prep))
	c.draw_set_transform(Vector2.ZERO)

static func companion(c:CanvasItem,p:Vector2,f:float,d,t:float) -> Vector2:
	var power:float = clampf(d.cast/.45,0,1) if d.fire else 0.0
	var base = p+Vector2(-66*f,-4)
	var points=PackedVector2Array()
	for i in range(26):
		var u=float(i)/25.0
		var neck = pow(u,5.0)*(24+power*43)
		points.append(base+Vector2((-50+u*87)*f,sin(u*12+t*(5 if d.player_moving else 2.8))*5-neck))
	c.draw_polyline(points,INK,13,true)
	c.draw_polyline(points,Color("#3e655f"),5,true)
	var head=points[points.size()-1]
	c.draw_circle(head,11,Color("#1b3b40"))
	Art.poly(c,[head+Vector2(1*f,-8),head+Vector2(17*f,-1),head+Vector2(7*f,6+power*4)],Color("#24464a"))
	c.draw_circle(head+Vector2(6*f,-3),2.4,FIRE if d.fire else GOLD)
	if d.fire:
		var secondary=head+Vector2(-17*f,-14)
		Art.line(c,points[points.size()-4],secondary,INK,9)
		c.draw_circle(secondary,7.5,Color("#234449"))
		c.draw_circle(secondary+Vector2(4*f,-2),2,FIRE)
		if power>0: c.draw_circle(head+Vector2(15*f,0),11+power*7,Color(1,.35,.10,.22))
	return head+Vector2(14*f,0)

static func fire_stream(c:CanvasItem,mouth:Vector2,d) -> void:
	if not d.fire or d.cast<=0: return
	var alpha:float = clampf(d.cast/.20,0,1)
	var target=Vector2(d.cast_target,478)
	var points=PackedVector2Array()
	for i in range(18):
		var u=float(i)/17.0
		var pt=mouth.lerp(target,u)+Vector2(0,-sin(u*PI)*38+sin(u*25+d.cast*25)*sin(u*PI)*7)
		points.append(pt)
	c.draw_polyline(points,Color(1,.24,.055,alpha*.24),27,true)
	c.draw_polyline(points,Color(1,.49,.14,alpha*.86),12,true)
	c.draw_polyline(points,Color(1,.91,.57,alpha*.96),4,true)
	for i in range(15):
		var u=fposmod(float(i)*.137+(1-d.cast/.45)*1.3,1.0)
		var pt=mouth.lerp(target,u)+Vector2(sin(i*4.2)*12,-sin(u*PI)*38+cos(i*3.1)*14)
		c.draw_circle(pt,2.0+float(i%3),Color(1,.71,.32,alpha*(1-u*.4)))

static func warning_ground(c:CanvasItem,d) -> void:
	if d.warning<=0:return
	var reach:float=225 if d.heavy else 165
	var duration:float=1.04 if d.heavy else (.63 if d.kind=="Ember Sentinel" else .82)
	var ratio:float=1-clampf(d.warning/duration,0,1)
	var col=Color(1,.30,.18,.85) if d.heavy else Color(.98,.69,.28,.82)
	var floor_y:float=555
	var start_x:float=maxf(85,d.enemy_x-reach)
	var end_x:float=minf(1195,d.enemy_x+reach)
	var span=end_x-start_x
	c.draw_rect(Rect2(start_x,floor_y-4,span,14),Color(col,0.085))
	c.draw_line(Vector2(start_x,floor_y+10),Vector2(end_x,floor_y+10),Color(col,.28+.40*ratio),2,true)
	for x in [start_x,end_x]:
		c.draw_line(Vector2(x,floor_y-7),Vector2(x,floor_y+12),col,3,true)
	var fill_x:float=span*ratio
	c.draw_rect(Rect2(start_x,floor_y+9,fill_x,3),col)

static func effects(c:CanvasItem,d) -> void:
	for event in d.effects:
		var age:float=event.age
		var a:float=clampf(1-age/.82,0,1)
		var x:float=event.x
		var pos=Vector2(x,474)
		var kind:String=event.kind
		var color:Color=FIRE if kind in ["fire","hurt"] else (MINT if kind in ["block","perfect_guard","counter"] else GOLD)
		if kind=="enemy_swing":
			if age<.28:
				var tail=1-age/.28
				var q=Vector2(x+event.face*68,482)
				var radius=99.0 if d.impact_heavy else 74.0
				c.draw_arc(q,radius,-1.12 if event.face>0 else PI-1.1,1.08 if event.face>0 else PI+1.1,24,Color(.99,.46,.22,tail*.9),8*tail+1,true)
				for i in range(7):
					var v=Vector2(event.face*(22+i*12),sin(i*3.1)*13)
					c.draw_circle(Vector2(x,547)+v*age*4,2+i%2,Color(.86,.57,.28,tail*.63))
			continue
		if kind=="dodge":
			for i in range(7):
				var dust=Vector2(x-event.face*(8+i*7)*age*5,548-age*(8+i%3*11))
				c.draw_circle(dust,4+i%3,Color(.76,.77,.64,a*.35))
			continue
		var early:float=clampf(1-age/.31,0,1)
		if early>0 and kind!="miss":
			var radius:float=14+age*100
			if kind in ["perfect_guard","block"]:
				c.draw_arc(pos,radius+17,0,TAU,36,Color(color,early*.9),4,true)
			else:
				c.draw_circle(pos,9+early*12,Color(color,early*.23))
				for i in range(10):
					var dir=Vector2.from_angle(float(i)*TAU/10.0+.21)
					var point=pos+dir*(18+age*(110+i%3*35))
					c.draw_line(point,point+dir*(5+early*13),Color(color,early*.95),2.0+early*2.0,true)
		var label:String=""
		if event.amount>0: label=("-" if kind=="hurt" else "")+str(roundi(event.amount))
		elif kind=="perfect_guard": label="PERFECT"
		elif kind=="block": label="BLOCK"
		elif kind=="miss": label="EVADED"
		if label!="":
			var q=pos+Vector2(0,-56-age*62)
			Art.centered(c,q+Vector2(1,2),label,28 if event.amount>0 else 19,Color(INK,a))
			Art.centered(c,q,label,28 if event.amount>0 else 19,Color(color,a))
