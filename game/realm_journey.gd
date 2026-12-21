extends RefCounted
## Read-only first-session planner. These are optional suggestions derived
## from acknowledged personal state; no extra quest, reward, RPC or save field.
const Sim=preload("res://trial_sim.gd")
const Wayfinder=preload("res://realm_wayfinder.gd")

static func row(title:String,detail:String,action:String,button:String)->Dictionary:
	return {"title":title,"detail":detail,"action":action,"button":button}

static func cards(frame:Dictionary,me:Dictionary,stock:Array,advancement:Array,build:int)->Array:
	if me.is_empty() or not frame.get("realm",false) or not frame.has("story") or me.get("hp",0)<=0 or frame.get("hub_fault",false) or frame.get("award_state",0)==2:return []
	var book:Array=frame.story
	if book.size()!=8:return []
	var result:Array=[]
	if book[7]:
		result.append(row("Explore Eldryth","Main story complete. Choose a new destination.","free","Explore"))
	else:
		var completed:=0
		for i in range(7):
			if int(book[i])&Sim.Story.CLAIM:completed+=1
		result.append(row("Follow the story","%d / 7 regional memories claimed. Resume your chosen clue."%completed,"story","Track"))
	if Sim.Progress.valid(advancement) and Sim.Progress.points(advancement)>0:
		result.append(row("Train character mastery","%d unspent points. Train while safe in Eldryth."%Sim.Progress.points(advancement),"skills","Skills"))
	elif int(me.commissions)<2:
		var step:="Speak to Steward Ilyra"
		if me.commission_active:
			step="Deliver the seal" if me.seal>0 else "Forge the seal" if me.ore>=3 else "Gather Lumenstone (%d / 3)"%me.ore
		var detail:="%s • %d / 2 commissions"%[step,me.commissions]
		result.append(row("Earn Waystation upgrades",detail,"commission","Track"))
	elif build>=Sim.Armor.BUILD and Sim.Armor.valid(me.get("armor")) and int(me.armor[0])==0:
		result.append(row("Forge your first chest piece","Sunward Vest • %d / 2 Aether, %d / 2 Sunresin"%[mini(me.aether,2),mini(int(stock[1]),2) if stock.size()==3 else 0],"armor_recipe","Track"))
	elif build>=Sim.Choices.BUILD and Sim.Choices.valid(me.get("weapon_choice")) and int(me.weapon_choice[0])==0:
		result.append(row("Choose a weapon style","Duelist or Channeler • %d / 3 Aether, %d / 2 Sunresin"%[mini(me.aether,3),mini(int(stock[1]),2) if stock.size()==3 else 0],"weapon_recipe","Track"))
	else:
		result.append(row("Plan your equipment","Compare owned gear and matched loadouts in your bag.","bag","Bag"))
	if Sim.Supplies.valid(stock):
		if int(stock[2])>0:
			result.append(row("Carry healing into the wilds","%d Wayfarer tonic(s) • press 5 when injured."%stock[2],"bag","Bag"))
		elif Sim.Supplies.can_brew(stock):
			result.append(row("Brew a Wayfarer tonic","Recipe ready: 2 Dawnleaf + 1 Sunresin.","tonic","Track"))
		else:
			result.append(row("Gather healing supplies","Dawnleaf %d / 2 • Sunresin %d / 1"%[mini(2,stock[0]),mini(1,stock[1])],"tonic","Track"))
	else:
		result.append(row("Check your supplies","Open your bag for the supplies supported by this realm.","bag","Bag"))
	var shelter:=Wayfinder.shelter_site(frame,me,stock) if build>=Sim.Relays.BUILD else -1
	if frame.phase!="outpost":
		result.append(row("Current adventure","Finish the current encounter or return safely.","return","Track return"))
	elif shelter>=0:
		var state:Dictionary=frame.near_relays[shelter]
		var detail:String=Sim.Relays.NAMES[shelter]+" • split the two posts" if state.mask==0 else "Your cache unlocked • %ds"%state.seconds if state.mask==Sim.Relays.READY else "Light the other signal • %ds"%state.seconds
		result.append(row("Adventure together",detail,"signal_shelter","Track"))
	elif int(me.expeditions)==0:
		result.append(row("Adventure together","Ashglass Verge • first expedition, take a friend.","ashglass","Track"))
	elif int(me.heartwood)==0:
		result.append(row("Adventure together","Heartwood Frontier • defend the grove with allies.","heartwood","Track"))
	elif int(me.tidal)==0:
		result.append(row("Adventure together","Tideglass Reservoir • restore the pumps with allies.","tideglass","Track"))
	else:
		result.append(row("Adventure together","Choose a hunt, exploration route or another expedition.","map","Map"))
	return result

static func layout(view:Vector2)->Dictionary:
	var w:=minf(640.,view.x-24.)
	var h:=minf(428.,view.y-24.)
	var r:=Rect2((view-Vector2(w,h))*.5,Vector2(w,h))
	var rows:Array[Rect2]=[]
	var buttons:Array[Rect2]=[]
	var step:=(h-114.)/4.
	for i in range(4):
		var card:=Rect2(r.position+Vector2(16.,78.+i*step),Vector2(w-32.,step-5.))
		rows.append(card)
		var bw:=minf(118.,w*.24)
		buttons.append(Rect2(card.end-Vector2(bw+9.,card.size.y*.5+14.),Vector2(bw,28.)))
	return {"panel":r,"rows":rows,"buttons":buttons}
