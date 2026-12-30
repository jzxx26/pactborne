extends RefCounted
## Sprite-rig combat presentation and short-lived, deterministic effects.
## All poses consume simulation state; never determine damage or collision.
const Art = preload("res://scripts/art.gd")
const Woodland = preload("res://scripts/woodland_art.gd")
const Rig = preload("res://scripts/sprite_rig.gd")
const INK = Color("#101c25")
const GOLD = Color("#ffd98f")
const FIRE = Color("#ff9b52")
const MINT = Color("#8ee6df")
const HERO_SCALE = .60
const BEAST_NAMES = {"Training":"construct","Cinderback":"cinderback","Ember Sentinel":"sentinel","Vault Sentry":"construct","Stone Watcher":"construct","Drowned Husk":"cinderback","Tide Warden":"sentinel","Rootbound Thornback":"rootbound","Stoneback":"stoneback"}
const SERPENTS = ["Stone Coil","Hollow Warden"]
const STONE = Color("#e3bb7e")
const WATER = Color("#8fdcf2")
const WATER_KINDS = ["Drowned Husk","Silt Stalker","Tide Warden"]
## Cool moonlight multiplies the daylight sprites into the arena painting.
const MOON = Color(.90,.96,1.06)
## Shake transform shared by every rig drawn in the current frame.
static var frame: Transform2D = Transform2D.IDENTITY
static var _glow: Texture2D

static func glow(c:CanvasItem,at:Vector2,size:float,col:Color) -> void:
	if _glow==null: _glow=Woodland.glow_texture()
	Woodland.glow(c,_glow,at,Vector2.ONE*size,col)

static func flash_tint(amount:float) -> Color:
	# Values above one push the sprite towards white for a readable hit flash.
	return Color(MOON.r+amount*1.35,MOON.g+amount*1.25,MOON.b+amount*1.2)

## Tapered, fading blade trail between two absolute sword angles.
static func slash(c:CanvasItem,center:Vector2,face:float,from:float,to:float,radius:float,alpha:float) -> void:
	var steps=18
	for layer in range(2):
		var points=PackedVector2Array()
		var colors=PackedColorArray()
		var indices=PackedInt32Array()
		for i in range(steps+1):
			var u=float(i)/steps
			var dir=Vector2.from_angle(lerpf(from,to,u))*Vector2(face,1)
			var width=(50.0 if layer==0 else 17.0)*pow(u,1.2)
			var col=Color(.55,.80,1.0,alpha*.60*u) if layer==0 else Color(1,.98,.90,alpha*u*u)
			points.append(center+dir*radius)
			points.append(center+dir*(radius-width))
			colors.append(col)
			colors.append(Color(col,0.0 if layer==0 else col.a*.3))
			if i<steps: indices.append_array(PackedInt32Array([i*2,i*2+1,i*2+2,i*2+1,i*2+3,i*2+2]))
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),indices,points,colors)

static func stance(t:float) -> Dictionary:
	var pose=Rig.rest_pose()
	var breath=sin(t*3.2)
	pose.hip=Vector2(-3,0)
	pose.near=-.34
	pose.near_knee=.26
	pose.far=.42
	pose.far_knee=.12
	pose.lean=.10+.018*breath
	pose.head=-.06+.02*sin(t*3.2-.6)
	pose.arm=1.12+.05*breath
	pose.fore=.10+.05*breath
	pose.blade=-.82+.05*sin(t*3.2-.5)
	pose.off_arm=2.0
	pose.off_fore=.55
	pose.cape=.08
	return pose

static func hero_pose(d,t:float,end_time:float) -> Dictionary:
	var pose=stance(t)
	if d.player_moving and d.swing<=0 and d.evade<=0:
		var walk=Rig.walk_pose(d.player_stride,t)
		for key in ["near","near_knee","far","far_knee","cape","flutter"]: pose[key]=walk[key]
		pose.lean+=.06
	if d.result==-1 and d.hp<=0:
		var fall=smoothstep(0.0,.55,end_time)
		var down=stance(0.0)
		down.near=.9; down.near_knee=1.75; down.far=.75; down.far_knee=1.65
		down.lean=.62; down.head=.42; down.arm=1.5; down.fore=1.3; down.blade=1.15
		down.off_arm=1.45; down.off_fore=1.3; down.cape=-.25
		return Rig.blend(pose,down,fall)
	if d.evade>0:
		var u=clampf((.38-d.evade)/.38,0,1)
		var tuck=sin(u*PI)
		var roll=Rig.rest_pose()
		roll.near=1.55; roll.near_knee=2.0; roll.far=1.35; roll.far_knee=1.9
		roll.lean=.75; roll.head=.45; roll.arm=1.0; roll.fore=.2; roll.blade=2.4
		roll.off_arm=.9; roll.off_fore=.6; roll.cape=.5; roll.flutter=2.2; roll.lift=84.0
		pose=Rig.blend(pose,roll,pow(tuck,.6))
		pose.spin=TAU*smoothstep(.04,.88,u)
		return pose
	if d.swing>0:
		var e:float=.38-d.swing
		var high:bool=d.strike_index%2==1
		var wind=pose.duplicate()
		var hit=pose.duplicate()
		wind.near=-.22; wind.near_knee=.42; wind.far=.18; wind.far_knee=.30; wind.hip=Vector2(-12,0)
		wind.lean=-.16; wind.head=.06; wind.off_arm=1.2; wind.off_fore=.3; wind.cape=-.05
		hit.near=-.72; hit.near_knee=.16; hit.far=.78; hit.far_knee=.30; hit.hip=Vector2(20,0)
		hit.lean=.30; hit.head=-.16; hit.off_arm=2.5; hit.off_fore=1.7; hit.cape=.55; hit.flutter=2.4
		if high:
			wind.arm=-2.05; wind.fore=-2.2; wind.blade=-2.75
			hit.arm=.50; hit.fore=.42; hit.blade=.72
		else:
			wind.arm=1.95; wind.fore=2.05; wind.blade=2.55
			hit.arm=-.35; hit.fore=-.50; hit.blade=-.92
		# Contact sits on the model's .19-second hit.
		if e<.12: pose=Rig.blend(pose,wind,ease(e/.12,.45))
		elif e<.21: pose=Rig.blend(wind,hit,smoothstep(.12,.21,e))
		else: pose=Rig.blend(hit,pose,smoothstep(.27,.38,e))
	elif d.guard:
		pose.near=-.50; pose.near_knee=.62; pose.far=.55; pose.far_knee=.55
		pose.lean=.16; pose.head=-.10; pose.arm=.62; pose.fore=-.35; pose.blade=-1.62
		pose.off_arm=.75; pose.off_fore=-.45
	elif d.hit_flash>0:
		var recoil=sin(clampf(d.hit_flash/.25,0,1)*PI*.5)
		pose.hip.x-=16*recoil
		pose.lean-=.42*recoil
		pose.head-=.26*recoil
		pose.arm+=.7*recoil
		pose.blade+=.9*recoil
		pose.far+=.3*recoil
	elif d.result==1:
		var lift=smoothstep(0.0,.55,end_time)
		var cheer=Rig.idle_pose(t)
		cheer.arm=-1.15; cheer.fore=-1.35; cheer.blade=-1.50; cheer.head=-.10
		pose=Rig.blend(pose,cheer,lift)
	return pose

static func hero(c:CanvasItem,p:Vector2,d,t:float,end_time:float) -> void:
	var face:float=d.dodge_face if d.evade>0 else d.direction()
	var pose=hero_pose(d,t,end_time)
	if d.evade>0:
		# Afterimages mark the path without implying a moved hitbox.
		var u=clampf((.38-d.evade)/.38,0,1)
		for i in range(3):
			var back=lerpf(d.dodge_origin,p.x,float(i)/3.0)
			if absf(back-p.x)>14: Rig.hero(c,Vector2(back,p.y),HERO_SCALE,face,pose,t,Color(.45,.80,1.0,.20*(1-u)*(i+1)/2.0),frame)
	var at=Rig.hero(c,p,HERO_SCALE,face,pose,t,flash_tint(d.hit_flash/.25 if d.hit_flash>0 else 0.0),frame)
	if d.swing>0:
		var e:float=.38-d.swing
		var high:bool=d.strike_index%2==1
		var from=-2.75 if high else 2.55
		var to=.72 if high else -.92
		var sweep=smoothstep(.12,.21,e)
		var alpha=1.0 if e<.22 else 1.0-smoothstep(.22,.34,e)
		var start=lerpf(from,to,smoothstep(.19,.36,e))
		var stop=lerpf(from,to,sweep)
		if sweep>.05 and absf(stop-start)>.05: slash(c,at.shoulder+Vector2(14*face,4),face,start,stop,91.0,alpha)
	if d.guard and d.evade<=0 and d.result==0:
		var center=p+Vector2(26*face,-66)
		for i in range(3):
			c.draw_arc(center,50+i*3,-1.2 if face>0 else PI-1.2,1.2 if face>0 else PI+1.2,24,Color(.55,.92,1.0,[.75,.28,.12][i]),[2.5,5.0,8.0][i],true)
		var glint=.5+.5*sin(t*9.0)
		c.draw_circle(at.tip,3+glint*2,Color(.8,1,1,.5))

# The Sentinel's end: it cracks with light, bursts, and leaves embers.
const BURST = 1.9

static func sentinel_end(c:CanvasItem,p:Vector2,face:float,t:float,e:float) -> void:
	var heart=p+Vector2(0,-92)
	if e<BURST:
		var u=e/BURST
		var rage=smoothstep(.10,1.0,u)
		var pose=Rig.beast_pose()
		var rear=sin(minf(u*1.5,1.0)*PI*.5)
		pose.tilt=-.36*rear
		pose.head=-.40*rear
		pose.lift=[40.0*rear,30.0*rear,0.0,0.0]
		pose.crouch=10.0*sin(u*PI)
		var shiver=Vector2(sin(t*61.0),cos(t*47.0)*.5)*(1.5+7.0*rage*rage)
		glow(c,heart,260+520*rage,Color(1,.42,.10,.20+.55*rage))
		# Shafts of light push out through the bark before it gives way.
		for i in range(11):
			var open=smoothstep(.18+i*.055,.30+i*.055,u)
			if open<=0.0: continue
			var a=i*2.399+t*.22
			var reach=(170.0+90.0*sin(i*4.1))*open*(.8+rage)
			var side=Vector2.from_angle(a).orthogonal()*(5.0+15.0*rage)
			var tip=heart+Vector2.from_angle(a)*reach
			c.draw_polygon(PackedVector2Array([heart-side*.3,tip-side,tip+side,heart+side*.3]),PackedColorArray([Color(1,.93,.70,.75*open),Color(1,.60,.20,0),Color(1,.60,.20,0),Color(1,.93,.70,.75*open)]))
		Rig.beast(c,"sentinel",p+shiver,.86,face,pose,t,Color.WHITE.lerp(Color(3.4,1.9,1.0),rage),frame)
		for i in range(26):
			var v=fposmod(t*(.5+rage)+i*.618,1.0)
			c.draw_circle(p+Vector2(sin(i*5.3)*110,-10-v*230),(1.4+2.6*rage)*(1-v)+.4,Color(1,.72,.32,(1-v)*rage))
		return
	var a=e-BURST
	var out=1.0-pow(1.0-clampf(a/1.1,0,1),3.0)
	glow(c,heart,900*out+260,Color(1,.55,.18,.75*(1.0-smoothstep(.1,1.8,a))))
	for i in range(4):
		var life=clampf(1.0-(a-i*.10)/1.0,0,1)
		if a>i*.10: c.draw_arc(heart,60+out*(420+i*95),0,TAU,90,Color(1,.78,.42,life*[.95,.6,.4,.25][i]),[9.0,5.0,3.0,2.0][i],true)
	# Splinters of bark and stone tumble out, then rest where they fall.
	for i in range(30):
		var dir=Vector2.from_angle(-PI*(.04+.92*fposmod(i*.618,1.0)))
		var speed=260.0+fposmod(i*97.0,330.0)
		var when=minf(a,1.5)
		var at=heart+dir*speed*when+Vector2(0,430*when*when)
		at.y=minf(at.y,p.y+8+i%5*5)
		var spin=i*1.7+(when*9.0 if at.y<p.y+8 else 0.0)
		var size=5.0+i%4*3.0
		var chunk=PackedVector2Array()
		for k in range(4): chunk.append(at+Vector2.from_angle(spin+k*TAU/4.0)*size*[1.0,.6,.9,.5][k])
		c.draw_colored_polygon(chunk,Color([Color("#5a3a28"),Color("#7b4a2c"),Color("#6c6a64")][i%3],1.0-smoothstep(2.6,4.6,a)))
	# A slow rain of embers rises for as long as the scene is on screen.
	for i in range(64):
		var v=fposmod(a*.16+i*.618,1.0)
		var spread=minf(1.0,a*1.6)
		c.draw_circle(p+Vector2(sin(i*3.7+a*.5)*520*spread*(.25+fposmod(i*.37,1.0)*.75),10-v*430),(1.0+i%3*.9)*(1.0-v*.6),Color(1,.60+.25*sin(i),.24,sin(v*PI)*minf(1.0,a*2.0)))

static func beast(c:CanvasItem,p:Vector2,d,t:float,end_time:float) -> void:
	if d.kind=="Ember Sentinel" and d.result==1:
		sentinel_end(c,p,-d.direction(),t,end_time)
		return
	if d.kind in SERPENTS:
		serpent_foe(c,p,d,t,end_time)
		return
	var face:float=-d.direction()
	var boss:bool=d.kind=="Ember Sentinel"
	var size=.86 if boss or d.kind=="Stoneback" else (.76 if d.kind in ["Elder Thornback","Vault Sentry"] else .82 if d.kind=="Tide Warden" else .70 if d.kind in ["Stone Watcher","Hollow Thornback","Drowned Husk","Silt Stalker","Rootbound Thornback"] else .60)
	var pose=Rig.beast_idle(t)
	if d.enemy_moving: pose=Rig.beast_walk(d.enemy_stride*1.25,1.0)
	var prep=0.0
	var offset=Vector2.ZERO
	if d.roar>0:
		# Ignition: rears up, shakes and bellows before the second phase.
		var swell=sin(clampf(1.0-d.roar,0,1)*PI)
		pose.tilt=-.30*swell
		pose.head=-.34*swell
		pose.lift=[30.0*swell,24.0*swell,0.0,0.0]
		offset=Vector2(sin(t*52.0)*3.0*swell,0)
	elif d.warning>0 and d.enemy_impact<.16:
		prep=smoothstep(0.0,1.0,1-d.warning/d.warning_total)
		if d.quaking:
			# Higher and longer than a heavy blow, then everything comes down.
			pose.tilt=-.50*prep
			pose.head=-.36*prep
			pose.lift=[52.0*prep,46.0*prep,0.0,0.0]
			pose.swing=[8.0*prep,4.0*prep,0.0,0.0]
			pose.crouch=-8.0*prep
			offset=Vector2(-18*face,0)*prep
		elif d.heavy:
			# Rear up: unmistakably different from the light head-butt.
			pose.tilt=-.34*prep
			pose.head=-.20*prep
			pose.lift=[34.0*prep,26.0*prep,0.0,0.0]
			pose.swing=[16.0*prep,10.0*prep,0.0,0.0]
			offset=Vector2(-14*face,2)*prep
		else:
			pose.crouch=16*prep
			pose.surge=-15*prep
			pose.head=.30*prep
			offset=Vector2(-10*face,0)*prep
		if d.lunging:
			# Coils low and long, then springs during the leap itself.
			pose.crouch=26*prep
			pose.surge=-26*prep
			if d.warning<d.LUNGE_TIME:
				pose.surge=34.0
				pose.crouch=0.0
				offset.y=-34*sin(d.warning/d.LUNGE_TIME*PI)
		var tremble=sin(t*46.0)*1.6*prep*prep
		offset.x+=tremble
	elif d.enemy_impact>0:
		face=d.impact_face
		var snap=sin(clampf(d.enemy_impact/.32,0,1)*PI*.62)
		pose.surge=30*snap
		pose.crouch=(20.0 if d.impact_heavy else 4.0)*snap
		pose.head=(-.10 if d.impact_heavy else -.38)*snap
		pose.swing=[26*snap,20*snap,-16*snap,-20*snap]
		offset=Vector2(face*(30 if d.impact_heavy else 22)*snap,0)
	elif d.recovering>0:
		# Panting with a lowered head advertises the opening.
		var tired=minf(1.0,d.recovering*2.5)
		pose.crouch=11*tired+3*sin(t*9.0)*tired
		pose.head=.26*tired
	if d.enemy_flash>0:
		var jolt=clampf(d.enemy_flash/.18,0,1)
		offset.x-=face*11*jolt
		pose.head-=.16*jolt
	var tint=flash_tint(clampf(d.enemy_flash/.18,0,1)*.9)
	if d.kind in ["Vault Sentry","Stone Watcher"]: tint*=Color(.80,.90,1.06)
	if d.kind in WATER_KINDS: tint*={"Drowned Husk":Color(.52,.78,.84),"Silt Stalker":Color(.62,.92,.98),"Tide Warden":Color(.50,.82,.96)}[d.kind]
	if d.kind=="Rootbound Thornback": tint*=Color(1.02,.96,.88)
	if d.kind=="Stoneback": tint*=Color(1.04,.98,.92)
	if d.kind=="Hollow Thornback": tint*=Color(.46,.42,.60)
	if d.kind=="Elder Thornback": tint*=Color(.88,.82,.92)
	if d.result==1:
		var fall=smoothstep(0.0,.55,end_time)
		pose=Rig.beast_pose()
		pose.crouch=46*fall
		pose.head=.42*fall
		pose.swing=[34*fall,26*fall,-30*fall,-34*fall]
		pose.squash=1.0-.16*fall
		tint=tint.lerp(Color(.42,.45,.52),fall)
		_dissolve(c,p,boss,end_time)
	var eye=Rig.beast(c,BEAST_NAMES.get(d.kind,"thornback"),p+offset,size,face,pose,t,tint,frame)
	if d.result!=1:
		var glow=Color("#ffb05a") if not d.kind in ["Thornback","Elder Thornback","Hollow Thornback"] else Color("#c9f07a")
		if d.kind in WATER_KINDS: glow=Color("#8cf0ff")
		if d.kind=="Hollow Thornback": glow=Color("#b18cff")
		if d.kind in ["Vault Sentry","Stone Watcher"]: glow=Color("#7ad0ff")
		if d.kind=="Stoneback": glow=Color("#ffcf7a")
		if d.warning>0: glow=Color("#ff4a30") if d.heavy or d.quaking else Color("#ffb64a")
		for i in range(3): c.draw_circle(eye,(4+i*5+prep*7)*size*1.4,Color(glow,[.55,.20,.09][i]*(.55+prep*.6)))
	if d.enraged and d.result!=1:
		glow(c,p+Vector2(0,-70),330+18*sin(t*7.0),Color(1,.34,.08,.30))
		for i in range(18):
			var v=fposmod(t*.9+i*.173,1.0)
			glow(c,p+Vector2(sin(i*4.7)*96+sin(t*5+i)*6,-6-v*150),34*(1-v)+8,Color(1,.42+.25*(1-v),.10,(1-v)*.55))
	if boss and d.result!=1:
		for i in range(12):
			var u=fposmod(t*.42+i*.137,1.0)
			c.draw_circle(p+Vector2(sin(i*7.3+t)*92,-30-u*165),1.2+2.0*(1-u),Color(1,.55+.25*sin(i),.22,(1-u)*.8))

## The great serpent: rears for heavy blows, lashes for light ones, and sinks.
static func serpent_foe(c:CanvasItem,p:Vector2,d,t:float,end_time:float) -> void:
	var great:bool=d.kind=="Hollow Warden"
	var size=.98 if great else .66
	var face:float=-d.direction()
	var pose=Rig.serpent_pose(t*(.8 if great else 1.1))
	var offset=Vector2.ZERO
	var prep=0.0
	if d.enemy_moving and not d.sunk: pose.coil+=5.0*sin(d.enemy_stride*2.4)
	if d.roar>0:
		var swell=sin(clampf(1.0-d.roar/.8,0,1)*PI)
		pose.reach+=Vector2(-30,-34)*swell
		pose.nod-=.30*swell
		offset.x=sin(t*52.0)*4.0*swell
	elif d.warning>0 and d.enemy_impact<.16:
		prep=smoothstep(0.0,1.0,1-d.warning/d.warning_total)
		if d.sunk:
			# Down through the floor, along beneath it, and up in one rush.
			var rise=smoothstep(d.LUNGE_TIME,0.0,d.warning)
			pose.sink=smoothstep(0.0,.26,1-d.warning/d.warning_total)*(1.0-rise)
			if pose.sink>=.98: return
		elif d.quaking:
			pose.reach+=Vector2(-52,-46)*prep
			pose.bow-=.22*prep
			pose.nod-=.34*prep
			pose.coil-=10.0*prep
		elif d.heavy:
			pose.reach+=Vector2(-46,-24)*prep
			pose.bow-=.26*prep
			pose.nod-=.16*prep
		else:
			pose.reach+=Vector2(-30,34)*prep
			pose.bow-=.10*prep
			pose.nod+=.12*prep
		if d.lunging and not d.sunk:
			pose.reach+=Vector2(-24,26)*prep
			if d.warning<d.LUNGE_TIME:
				pose.reach=Vector2(96,30)
				offset.y=-30*sin(d.warning/d.LUNGE_TIME*PI)
		offset.x+=sin(t*46.0)*1.8*prep*prep
	elif d.enemy_impact>0:
		face=d.impact_face
		var snap=sin(clampf(d.enemy_impact/.32,0,1)*PI*.62)
		pose.reach+=Vector2(112,86 if d.impact_heavy else 58)*snap
		pose.bow+=(.30 if d.impact_heavy else .16)*snap
		pose.nod+=.16*snap
		offset.x=face*20*snap
	elif d.recovering>0:
		var tired=minf(1.0,d.recovering*2.5)
		pose.reach+=Vector2(16,46+4*sin(t*7.0))*tired
		pose.bow+=.26*tired
	if d.enemy_flash>0:
		var jolt=clampf(d.enemy_flash/.18,0,1)
		offset.x-=face*12*jolt
		pose.nod-=.14*jolt
	var tint=flash_tint(clampf(d.enemy_flash/.18,0,1)*.9)*(Color(.70,.68,.84) if great else Color(1.0,.84,.66))
	if d.result==1:
		var fall=smoothstep(0.0,.9,end_time)
		var down=Rig.serpent_rest(1.0)
		for key in pose: pose[key]=lerp(pose[key],down[key],fall)
		# The Warden only stops. Smaller things go back to being rock.
		tint=tint.lerp(Color(.62,.62,.72) if great else Color(.46,.45,.46),fall)
		if not great: _dissolve(c,p,false,end_time)
	var eye=Rig.serpent(c,p+offset+Vector2(0,8),size,face,pose,t if d.result!=1 else 0.0,tint,frame)
	if d.result!=1 and pose.sink<.4:
		var col=Color("#b9a4ff") if great else Color("#ffcf7a")
		if d.warning>0: col=Color("#ff4a30") if d.heavy or d.quaking else Color("#ffb64a")
		for i in range(3): c.draw_circle(eye,(4+i*6+prep*8)*size,Color(col,[.60,.22,.10][i]*(.55+prep*.6)))

static func _dissolve(c:CanvasItem,p:Vector2,boss:bool,age:float) -> void:
	var col=FIRE if boss else Color("#cfe39a")
	for i in range(26):
		var u=clampf(age*1.1-fposmod(i*.618,1.0)*.5,0.0,1.0)
		if u>0.0 and u<1.0: c.draw_circle(p+Vector2(sin(i*5.1)*85,-18-fposmod(i*31.0,75.0)-u*110),3.2*(1-u)+.6,Color(col,(1-u)*.85))

static func companion(c:CanvasItem,p:Vector2,f:float,d,t:float) -> Vector2:
	if not d.companion: return p
	var power=0.0
	if d.water and d.tide_cast>0: power=sin(clampf(d.tide_cast/.60,0,1)*PI)*.8
	if d.earth and d.stone_cast>0: power=sin(clampf(d.stone_cast/.45,0,1)*PI)*.5
	if d.fire and d.cast>0: power=sin(clampf(d.cast/.45,0,1)*PI)
	var mouth=Rig.snake(c,p+Vector2(-92*f,4),.42 if d.fire else .36,f,d.fire,t,2.0 if d.player_moving else 1.0,power,MOON,frame)
	if d.fire and d.cast>0:
		for i in range(3): c.draw_circle(mouth,7+i*8+power*5,Color(1,.5+.12*(2-i),.2,[.6,.25,.10][i]*power))
	return mouth

static func fire_stream(c:CanvasItem,mouth:Vector2,d) -> void:
	if not d.fire or d.cast<=0: return
	var alpha:float=clampf(d.cast/.20,0,1)
	var reach:float=clampf((.45-d.cast)/.12,0,1)
	var target=mouth.lerp(Vector2(d.cast_target,478),reach)
	# Overlapping soft puffs: red outer heat, orange body and a pale core.
	for layer in range(3):
		for i in range(34):
			var u=fposmod(i/34.0+(.45-d.cast)*2.4,1.0)
			var width=lerpf(9.0,30.0,u)
			var pt=mouth.lerp(target,u)+Vector2(0,-sin(u*PI)*34)
			pt+=Vector2(sin(i*4.2+d.cast*31),cos(i*3.1+d.cast*27))*width*.34
			var col:Color=[Color(.95,.20,.05,.34),Color(1,.50,.12,.62),Color(1,.93,.62,.85)][layer]
			glow(c,pt,width*[4.2,2.6,1.25][layer],Color(col,col.a*alpha*(1.0-u*.25)))
	if reach>=1.0 and d.cast_hit:
		glow(c,target,210,Color(1,.55,.18,.75*alpha))
		for i in range(12):
			var dir=Vector2.from_angle(i*TAU/12.0+.3)
			var far=(.33-d.cast)*260.0*(.6+.4*sin(i*5.0))
			c.draw_circle(target+dir*far+Vector2(0,far*far*.004),2.6*alpha,Color(1,.80,.40,alpha))

## A wave that rises beside the player and breaks over its target.
static func tide_wave(c:CanvasItem,d,t:float) -> void:
	if d.tide_cast<=0: return
	var u:float=1.0-d.tide_cast/.60
	var f:float=signf(d.tide_target-d.player_x) if absf(d.tide_target-d.player_x)>1 else 1.0
	var front:float=lerpf(d.player_x+f*20,d.tide_target+f*36,smoothstep(0.0,.62,u))
	var tall:float=178.0*pow(sin(clampf(u*1.08,0,1)*PI),.7)
	var alpha:float=1.0-smoothstep(.74,1.0,u)
	if tall<4.0: return
	glow(c,Vector2(front-f*50,554-tall*.5),440,Color(.30,.78,1.0,.40*alpha))
	# Built from upright slices, so the shape can never fold over itself.
	for layer in range(3):
		var back:float=[260.0,190.0,120.0][layer]
		var high:float=tall*[1.0,.78,.50][layer]
		var tops=PackedVector2Array()
		for i in range(19):
			var k=i/18.0
			var lift=high*(pow(k,1.5) if k<.86 else pow(.86,1.5)*(1.0-smoothstep(.86,1.0,k)*.55))
			tops.append(Vector2(front-f*back*(1.0-k)+f*k*k*16,minf(554-lift-sin(t*15.0+i*.9+layer)*3.0,555.0)))
		var col:Color=[Color("#12465f"),Color("#2b86a8"),Color("#7fd2ea")][layer]
		for i in range(18):
			c.draw_polygon(PackedVector2Array([tops[i],tops[i+1],Vector2(tops[i+1].x,556),Vector2(tops[i].x,556)]),PackedColorArray([Color(col.lightened(.18),.86*alpha),Color(col.lightened(.18),.86*alpha),Color(col,.60*alpha),Color(col,.60*alpha)]))
		c.draw_polyline(tops,Color(.92,1.0,1.0,[.95,.45,.30][layer]*alpha),[5.0,2.5,2.0][layer],true)
	# The lip curls over, throwing foam ahead of it.
	for i in range(34):
		var k=fposmod(i*.618+t*1.9,1.0)
		var at=Vector2(front+f*(-26+k*86),554-tall*(.86-k*k*.80)+sin(i*2.3)*13)
		c.draw_circle(at,(2.2+i%4*1.5)*(1.0-k*.4),Color(.94,1.0,1.0,.9*alpha*(1.0-k*.7)))

## Plates of rock that hang in front of the player for as long as Stone holds.
static func stone_skin(c:CanvasItem,p:Vector2,d,t:float) -> void:
	if d.stone<=0 or d.result!=0: return
	var f:float=d.direction()
	var fade:float=clampf(d.stone/.25,0,1)*clampf((d.stone_total-d.stone)/.10+.25,0,1)
	var firm:float=1.0 if d.guard else .72
	var middle=p+Vector2(8*f,-66)
	glow(c,middle,230,Color(.92,.70,.36,.20*fade))
	for i in range(7):
		var a=lerpf(-1.25,1.25,i/6.0)
		var far=62.0+(0.0 if d.guard else 9.0*sin(t*5.0+i))
		var at=middle+Vector2(cos(a)*far*f,sin(a)*far*1.12)
		var side=Vector2.from_angle(a*f if f>0 else PI-a)
		var up=side.orthogonal()
		var s=15.0+i%2*3.0
		var plate=[at+up*s,at+up*s*.5+side*s*.62,at-up*s*.6+side*s*.56,at-up*s,at-up*s*.5-side*s*.5,at+up*s*.6-side*s*.5]
		var rim=plate.map(func(v): return at+(v-at)*1.16)
		Art.poly(c,rim,Color(.10,.08,.07,.85*fade))
		Art.poly(c,plate,Color(Color("#a08a6e").lerp(Color("#7d6c58"),i%3*.4),.94*fade*firm))
		Art.poly(c,[plate[0],plate[1],at,plate[5]],Color(Color("#d6bd95"),.80*fade*firm))
	# What is left of it, on the ground.
	c.draw_set_transform_matrix(frame*Transform2D(Vector2(1,0),Vector2(0,.30),p+Vector2(0,3)))
	c.draw_arc(Vector2.ZERO,58,-PI*.5,-PI*.5+TAU*clampf(d.stone/d.stone_total,0,1),44,Color(STONE,.85),6,true)
	c.draw_set_transform_matrix(frame)

## Rings of river water, one for each layer still standing.
static func shell(c:CanvasItem,p:Vector2,d,t:float) -> void:
	if d.result!=0: return
	if d.slow>0:
		for i in range(12):
			var u=fposmod(t*.9+i*.083,1.0)
			c.draw_circle(p+Vector2(sin(i*4.4)*92,-150+u*150),2.4*(1-u*.5),Color(WATER,.75*(1-u)*clampf(d.slow,0,1)))
		c.draw_arc(p+Vector2(0,-2),84,PI,TAU,30,Color(WATER,.25*clampf(d.slow,0,1)),5,true)
	if d.shell<=0: return
	var middle=p+Vector2(0,-88)
	glow(c,middle,430,Color(.25,.70,1.0,.24+.04*sin(t*2.2)))
	for layer in range(d.shell):
		var wide=Vector2(158+layer*17,112+layer*13)
		var line=PackedVector2Array()
		for i in range(49):
			var a=i*TAU/48.0
			line.append(middle+Vector2(cos(a)*wide.x,sin(a)*wide.y)*(1.0+.022*sin(a*5.0+t*(3.0+layer)+layer*2)))
		if layer==0: c.draw_colored_polygon(line.slice(0,48),Color(.30,.72,.92,.15))
		c.draw_polyline(line,Color(.55,.88,1.0,.42),8,true)
		c.draw_polyline(line,Color(.92,1.0,1.0,.80),2.4,true)
		for i in range(5):
			var a=t*(.9+layer*.3)*(1 if layer%2 else -1)+i*TAU/5.0
			c.draw_circle(middle+Vector2(cos(a)*wide.x,sin(a)*wide.y),5.5,Color(.86,.98,1.0,.9))

## Camera kick derived from recent impacts, so replaying state is identical.
static func shake(d) -> Vector2:
	var power=0.0
	for event in d.effects:
		if event.kind=="quake":
			# The floor keeps moving after everything else has settled.
			power=maxf(power,19.0*pow(1.0-clampf(event.age/.70,0,1),1.6))
			continue
		if event.age>.26: continue
		var strength:float={"strike":5.0,"counter":9.0,"fire":8.0,"hurt":11.0,"block":5.0,"perfect_guard":6.0,"ignite":16.0,"tide":7.0,"shell_break":14.0,"shell_up":7.0,"quake":19.0,"stone_block":9.0,"sink":7.0}.get(event.kind,0.0)
		power=maxf(power,strength*pow(1.0-event.age/.26,2.0))
	var wobble:float=d.effects[-1].age*95.0 if not d.effects.is_empty() else 0.0
	return Vector2(sin(wobble),cos(wobble*1.37)*.6)*power

## Seconds to freeze the presentation and simulation together on contact.
static func hit_stop(kind_id:String) -> float:
	return {"strike":.045,"counter":.09,"fire":.06,"hurt":.07,"perfect_guard":.08,"block":.03,"ignite":.10,"tide":.05,"shell_break":.12,"quake":.07,"stone_block":.09}.get(kind_id,0.0)

## The path of a coming leap: dashes that fill up, and a ring that closes on
## the landing spot exactly when it is time to guard.
static func _leap_arc(c:CanvasItem,d,ratio:float,col:Color) -> void:
	var from=Vector2(d.enemy_x,470)
	var to=Vector2(d.player_x,500)
	var steps=14
	for i in range(steps):
		var u=(i+.15)/steps
		var v=(i+.70)/steps
		var a=from.lerp(to,u)-Vector2(0,sin(u*PI)*92)
		var b=from.lerp(to,v)-Vector2(0,sin(v*PI)*92)
		var on=u<=ratio
		c.draw_line(a,b,Color(col,.95 if on else .28),6 if on else 3,true)
	var ring=lerpf(118.0,40.0,ratio)
	var now:bool=d.warning<=d.PERFECT
	c.draw_set_transform_matrix(frame*Transform2D(Vector2(1,0),Vector2(0,.34),Vector2(d.player_x,551)))
	c.draw_arc(Vector2.ZERO,40,0,TAU,48,Color(1,.9,.7,.55),3,true)
	c.draw_arc(Vector2.ZERO,ring,0,TAU,56,Color("#8dffc9") if now else col,8 if now else 5,true)
	c.draw_set_transform_matrix(frame)

## A quake has no edge: the whole floor glows, hottest near its source, and
## cracks run out from under it as the moment comes closer.
static func _quake_ground(c:CanvasItem,d) -> void:
	var ratio:float=1-clampf(d.warning/d.warning_total,0,1)
	var near:bool=d.warning<=.45
	for i in range(37):
		var x=85.0+i*30.0
		var u=1.0-smoothstep(d.QUAKE_NEAR,d.QUAKE_FAR,absf(x+15-d.enemy_x))
		c.draw_rect(Rect2(x,549,30,18),Color(1,.40,.16,(.07+.26*u)*(.45+.75*ratio)))
	for s in [-1.0,1.0]:
		var line=PackedVector2Array([Vector2(d.enemy_x,556)])
		var at=d.enemy_x
		for i in range(26):
			at+=s*24.0
			if absf(at-d.enemy_x)>640.0*ratio or at<85 or at>1195: break
			line.append(Vector2(at,556+sin(i*2.4)*5.0+(i%2)*3.0))
		if line.size()>1:
			c.draw_polyline(line,Color(.12,.05,.03,.9),7,true)
			c.draw_polyline(line,Color(1,.64,.28,.95),2.6,true)
	c.draw_set_transform_matrix(frame*Transform2D(Vector2(1,0),Vector2(0,.26),Vector2(d.player_x,553)))
	c.draw_arc(Vector2.ZERO,lerpf(120.0,52.0,ratio),0,TAU,56,Color("#8dffc9") if near and d.stone>0 else Color(1,.46,.22,.95),8 if near else 5,true)
	c.draw_set_transform_matrix(frame)
	for i in range(14):
		var u=fposmod(d.warning*1.7+i*.618,1.0)
		c.draw_circle(Vector2(d.enemy_x+sin(i*4.4)*170,550-(1-u)*46*ratio),2.0+i%3,Color(.86,.72,.52,.8*u*ratio))

static func warning_ground(c:CanvasItem,d) -> void:
	if d.warning<=0 or d.result!=0:return
	if d.quaking:
		_quake_ground(c,d)
		return
	var reach:float=d.reach()
	var ratio:float=1-clampf(d.warning/d.warning_total,0,1)
	var col=Color(1,.30,.18,.85) if d.heavy else Color(.98,.69,.28,.82)
	var floor_y:float=555
	var start_x:float=maxf(85,d.enemy_x-reach)
	var end_x:float=minf(1195,d.enemy_x+reach)
	if d.lunging:
		# A leap lands on the player, so that is where the danger is drawn.
		col=Color(1,.52,.16,.95)
		start_x=maxf(85,minf(d.enemy_x-60,d.player_x-70))
		end_x=minf(1195,maxf(d.enemy_x+60,d.player_x+70))
		_leap_arc(c,d,ratio,col)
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
		var color:Color=WATER if kind=="tide" else FIRE if kind in ["fire","hurt"] else STONE if kind in ["stone_block","stagger"] else (MINT if kind in ["block","perfect_guard","counter"] else GOLD)
		if kind=="enemy_swing":
			if age<.28:
				# Three raking claw marks, plus a ground burst for heavy slams.
				var grow=clampf(age/.07,0,1)
				var fade=1.0-smoothstep(.08,.28,age)
				var reach=1.35 if d.impact_heavy else 1.0
				for claw in range(3):
					var top=Vector2(x+event.face*(62+claw*19),428-claw*5)
					var sweep=PackedVector2Array()
					for i in range(9):
						var u=i/8.0*grow
						sweep.append(top+Vector2(event.face*(sin(u*PI*.75)*30-u*8),u*92)*reach)
					for i in range(8):
						var body=sin((i+.5)/8.0*PI)
						c.draw_line(sweep[i],sweep[i+1],Color(1,.42,.20,.50*fade),3+11*body,true)
						c.draw_line(sweep[i],sweep[i+1],Color(1,.93,.80,fade),1+4*body,true)
				if d.impact_heavy:
					for i in range(14):
						var side=-1.0 if i%2 else 1.0
						var v=Vector2(event.face*70+side*(18+i*9)*(.4+age*4.0),-sin(age/.28*PI)*(10+i*5%31))
						glow(c,Vector2(x,550)+v,26+age*50,Color(.72,.62,.48,.50*fade))
			continue
		if kind in ["shell_break","shell_up"]:
			var breaking:bool=kind=="shell_break"
			var ease_out=1.0-pow(1.0-clampf(age/.82,0,1),2.4)
			var grow=ease_out if breaking else 1.0-ease_out
			glow(c,Vector2(x,460),260+grow*420,Color(.35,.80,1.0,.55*a))
			for i in range(3): c.draw_arc(Vector2(x,460),110+grow*(230+i*46),0,TAU,64,Color(.75,.96,1.0,a*[.9,.5,.25][i]),[6.0,3.5,2.0][i],true)
			for i in range(30):
				var dir=Vector2.from_angle(i*2.399)
				c.draw_circle(Vector2(x,460)+dir*(120+grow*(150+i%5*44))+Vector2(0,age*age*190 if breaking else 0.0),(3.0+i%4*1.6)*a,Color(.85,.98,1.0,a))
			continue
		if kind=="quake":
			var out=1.0-pow(1.0-clampf(age/.82,0,1),2.2)
			for i in range(30):
				var side=-1.0 if i%2 else 1.0
				var far=(26+i*21)*side
				if absf(far)>out*760: continue
				var since=clampf(out-absf(far)/760.0,0,1)
				var high=sin(clampf(since*2.4,0,1)*PI)*(34+i*13%46)
				var at=Vector2(x+far,552-high)
				glow(c,Vector2(x+far,548),70+since*90,Color(.78,.66,.48,.42*a))
				Art.poly(c,[at+Vector2(-8,4),at+Vector2(-5,-7),at+Vector2(4,-9),at+Vector2(9,1),at+Vector2(2,7)],Color([Color("#7d7063"),Color("#5f554b"),Color("#94836f")][i%3],a))
			continue
		if kind=="sink":
			for i in range(18):
				var dir=Vector2.from_angle(-PI*(.10+.80*i/17.0))
				var at=Vector2(x,552)+dir*(30+age*230)*Vector2(1.2,.7)+Vector2(0,age*age*330)
				c.draw_circle(at,(5+i%4*2)*a,Color([Color("#7d6a55"),Color("#5f5245"),Color("#9c8566")][i%3],a))
			glow(c,Vector2(x,548),220,Color(.80,.68,.48,.45*a))
			continue
		if kind=="stone_up":
			for i in range(12):
				var side=Vector2.from_angle(i*TAU/12.0)
				var at=Vector2(x,488)+side*(120*(1.0-smoothstep(0.0,.22,age))+46)
				if age<.26: c.draw_circle(at,4.5,Color(STONE,1.0-age/.26))
			continue
		if kind=="ignite":
			var wave=smoothstep(0.0,.82,age)
			glow(c,Vector2(x,440),260+wave*520,Color(1,.45,.12,.55*a))
			for i in range(3): c.draw_arc(Vector2(x,440),40+wave*(330+i*46),0,TAU,64,Color(1,.62,.25,a*[.8,.4,.2][i]),[5.0,3.0,2.0][i],true)
			continue
		if kind=="dodge":
			for i in range(7):
				var dust=Vector2(x-event.face*(8+i*7)*age*5,548-age*(8+i%3*11))
				c.draw_circle(dust,4+i%3,Color(.76,.77,.64,a*.35))
			continue
		var early:float=clampf(1-age/.31,0,1)
		if early>0 and kind!="miss":
			var radius:float=14+age*100
			if kind in ["perfect_guard","block","stone_block"]:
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
		elif kind=="stone_block": label="STONE HOLDS"
		elif kind=="stagger": label="STAGGERED"
		elif kind=="miss": label="EVADED"
		if label!="":
			var q=pos+Vector2(0,-56-age*62)
			Art.centered(c,q+Vector2(1,2),label,28 if event.amount>0 else 19,Color(INK,a))
			Art.centered(c,q,label,28 if event.amount>0 else 19,Color(color,a))
