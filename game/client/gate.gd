extends CanvasLayer

# Sign-in, account creation, recovery, server choice and character selection.
# Launch → Log in → Select character → Enter world. Connection details stay
# behind the small Server link unless something goes wrong. It goes on from the
# loading screen (0.64): Gawky moves over and it stands beside him (splash.gd).

const INK := Color("10241fee")
const GOLD := Color("c89f60")
const BRIGHT := Color("edca82")
const PAPER := Color("fff0ce")
const MUTED := Color("c9c0a4")
const WARN := Color("f29a7a")
const Wardrobe = preload("res://wardrobe.gd")
const Splash = preload("res://splash.gd")
const Touch = preload("res://touch.gd")
const STANDS := .71                  # how far across the screen its middle is

var net
var panel := PanelContainer.new()
var shade: Control = Splash.portrait()
var stack := VBoxContainer.new()
var status := Label.new()
var screen := ""
var fields := {}
var registration := "invite"
var server_line := ""
var characters := []
var chosen := ""
var account_title := ""
var limit := 4

# Where a phone gets a newer game from: nothing is ever fetched by the game there.
static func shop_of(system: String) -> Dictionary:
	if system=="Android":
		return {"name":"Google Play","by":"Google","link":"https://play.google.com/store/apps/details?id=org.mmoconcept.kettlewick"}
	return {"name":"TestFlight","by":"Apple","link":"itms-beta://"}

func build(owner_net):
	net = owner_net
	layer = 5
	add_child(shade)
	Splash.aside(1.0,shade)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.anchor_left = STANDS
	panel.anchor_right = STANDS
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := StyleBoxFlat.new()
	box.bg_color = INK
	box.border_color = GOLD
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(22)
	box.shadow_color = Color(0,0,0,.35)
	box.shadow_size = 10
	panel.add_theme_stylebox_override("panel",box)
	panel.add_child(stack)
	stack.custom_minimum_size.x = 400
	stack.add_theme_constant_override("separation",9)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.custom_minimum_size.x = 380
	net.updates.changed.connect(show_update)

func _process(_dt):
	if fields.has("bar"):
		count()
	if net.coast.touch and net.coast.touch.large>1:
		grow(net.coast.touch)

# On a phone it is as large as there is room for, or nothing in it is large enough for a finger.
func grow(touch):
	var room := get_viewport().get_visible_rect().size
	var beside: float = (room.x*(1-STANDS)-touch.insets().z)*2-16
	panel.pivot_offset = panel.size*.5
	panel.scale = Vector2.ONE*clampf(minf((room.y-20)/panel.size.y,beside/panel.size.x),.7,touch.large)

func visible_gate() -> bool:
	return panel.visible

func hide_gate():
	panel.hide()
	shade.hide()

func reveal():
	panel.show()
	shade.show()

# ---------------------------------------------------------------- widgets

func clear():
	fields.clear()
	for child in stack.get_children():
		stack.remove_child(child)
		if child!=status:
			child.queue_free()

# Deferred, so the screen may have changed again before it runs.
func focus(control: Control):
	# On a phone the keys would come up over half of it before anybody asked.
	if not Touch.here() and is_instance_valid(control) and control.is_inside_tree() and control.is_visible_in_tree():
		control.grab_focus()

func heading(subtitle: String):
	var title := Label.new()
	title.text = "T H R I C E   O W E D"      # the game. The town and the server keep their names.
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color",BRIGHT)
	title.add_theme_font_size_override("font_size",26)
	stack.add_child(title)
	if subtitle:
		var sub := label(subtitle,MUTED,14)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(sub)
	stack.add_child(status)

func label(text: String,color:=PAPER,font_size:=15) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",font_size)
	return l

func style(control: Control,fill:=Color("0b1a17"),border:=Color("8f744a"),font_color:=PAPER):
	for state in ["normal","focus","read_only","hover","pressed","disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = fill if state!="hover" and state!="pressed" else fill.lightened(.08)
		s.border_color = GOLD if state in ["focus","hover"] else border
		s.set_border_width_all(1)
		s.set_corner_radius_all(5)
		s.content_margin_left = 12
		s.content_margin_right = 12
		s.content_margin_top = 6
		s.content_margin_bottom = 6
		control.add_theme_stylebox_override(state,s)
	control.add_theme_color_override("font_color",font_color)
	control.add_theme_color_override("font_placeholder_color",Color("8d8a78"))
	control.add_theme_color_override("font_hover_color",BRIGHT)
	control.add_theme_color_override("font_disabled_color",Color("7f7d6f"))

func field(key: String,caption: String,secret:=false,value:="",limit_length:=64) -> LineEdit:
	stack.add_child(label(caption,MUTED,13))
	var edit := LineEdit.new()
	edit.secret = secret
	edit.text = value
	edit.max_length = limit_length
	edit.custom_minimum_size.y = 34
	style(edit)
	edit.text_submitted.connect(func(_t): advance(key))
	stack.add_child(edit)
	fields[key] = edit
	return edit

func button(text: String,action: Callable,primary:=false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 36 if primary else 28
	if primary:
		style(b,Color("2e4a37"),GOLD,BRIGHT)
	else:
		b.flat = true
		b.add_theme_color_override("font_color",MUTED)
		b.add_theme_color_override("font_hover_color",BRIGHT)
		b.add_theme_font_size_override("font_size",13)
	b.pressed.connect(action)
	return b

func row(controls: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation",14)
	for c in controls:
		h.add_child(c)
	stack.add_child(h)
	return h

func say(text: String,warn:=false):
	status.text = text
	status.visible = text!=""
	status.add_theme_color_override("font_color",WARN if warn else PAPER)

func text_of(key: String) -> String:
	return fields[key].text.strip_edges() if fields.has(key) else ""

# Enter moves to the next empty field, then submits.
func advance(key: String):
	var keys := fields.keys()
	var i := keys.find(key)
	for k in keys.slice(i+1):
		if fields[k].text=="":
			fields[k].grab_focus()
			return
	submit()

func submit():
	match screen:
		"login": sign_in()
		"register": register()
		"recover": recover()
		"characters": create()
		"server": save_server()

func footer():
	var where := server_line if server_line else "No server chosen"
	row([button("Server · "+where,show_server),button("Credits",show_credits)])

# ---------------------------------------------------------------- screens

# Who made what the game borrows. The icons ask for this (CC BY 3.0).
func show_credits():
	screen = "credits"
	clear()
	reveal()
	heading("Credits")
	say("")
	var text := RichTextLabel.new()
	text.custom_minimum_size = Vector2(400,400)
	text.bbcode_enabled = true
	text.add_theme_color_override("default_color",PAPER)
	for size in ["normal_font_size","bold_font_size"]:
		text.add_theme_font_size_override(size,13)
	text.append_text(credits(FileAccess.get_file_as_string("res://CREDITS.md").trim_prefix("# Credits")))
	stack.add_child(text)
	stack.add_child(button("Back",func(): show_login(),true))

# CREDITS.md as plain reading: headings in brass, tables as lines.
static func credits(source: String) -> String:
	var gaps := RegEx.create_from_string("\\n{3,}")
	var links := RegEx.create_from_string("\\[([^\\]]+)\\]\\([^)]+\\)")
	var out := ""
	for line in links.sub(source,"$1",true).replace("[","[lb]").split("\n"):
		if line.begins_with("#"):
			out += "\n\n[color=#edca82]"+line.lstrip("# ")+"[/color]\n\n"
		elif line.begins_with("|"):
			var cells: PackedStringArray = line.trim_prefix("|").trim_suffix("|").split("|")
			if not cells[0].strip_edges().begins_with("---"):
				out += "\n"+"  ·  ".join(Array(cells).map(func(c): return c.strip_edges()))+"\n"
		else:
			out += line+" " if line.strip_edges() else "\n\n"
	return gaps.sub(out,"\n\n",true).strip_edges()

func show_login(message:="",warn:=false):
	screen = "login"
	clear()
	reveal()
	heading("")
	say(message,warn)
	var remembered: String = net.profile.remembered_account()
	field("account","Account",false,remembered,24)
	field("password","Password",true,"",128)
	var keep := CheckBox.new()
	keep.text = "Remember account name"
	keep.button_pressed = net.profile.cfg.get_value("account","remember",true)
	keep.add_theme_color_override("font_color",MUTED)
	keep.add_theme_font_size_override("font_size",13)
	keep.focus_mode = Control.FOCUS_NONE
	stack.add_child(keep)
	fields["remember"] = keep
	stack.add_child(button("Enter",sign_in,true))
	row([button("Create an account",show_register),button("Forgot password",show_recover)])
	footer()
	focus.call_deferred(fields.password if remembered else fields.account)

func sign_in():
	var account := text_of("account")
	var password: String = fields.password.text
	if account.is_empty() or password.is_empty():
		return say("Enter your account name and password.",true)
	net.profile.remember(account,fields.remember.button_pressed)
	net.begin({"op":"login","account":account,"password":password})

func show_register(message:="",warn:=false):
	screen = "register"
	clear()
	reveal()
	heading("Create an account")
	say(message if message else "Your account is private. Travelers are what others see.",warn)
	field("account","Account name (3–24 letters or numbers)",false,text_of("account"),24)
	field("password","Password (at least 8 characters)",true,"",128)
	field("again","Password again",true,"",128)
	if registration!="open":
		field("invite","Invitation code from your host",false,"",20)
	stack.add_child(button("Create account and enter",register,true))
	row([button("Back to sign in",show_login)])
	footer()
	focus.call_deferred(fields.account)

func register():
	var account := text_of("account")
	if fields.password.text!=fields.again.text:
		return say("The two passwords differ.",true)
	if account.length()<3 or fields.password.text.length()<8:
		return say("Use an account name of at least 3 letters and a password of at least 8 characters.",true)
	net.profile.remember(account,true)
	net.begin({"op":"register","account":account,"password":fields.password.text,"invite":text_of("invite")})

func show_recover(message:="",warn:=false):
	screen = "recover"
	clear()
	reveal()
	heading("Reset your password")
	say(message if message else "Ask your host for a recovery code.",warn)
	field("account","Account",false,text_of("account"),24)
	field("code","Recovery code",false,"",20)
	field("password","New password",true,"",128)
	field("again","New password again",true,"",128)
	stack.add_child(button("Reset and enter",recover,true))
	row([button("Back to sign in",show_login)])
	footer()

func recover():
	if fields.password.text!=fields.again.text:
		return say("The two passwords differ.",true)
	net.begin({"op":"recover","account":text_of("account"),"code":text_of("code"),"password":fields.password.text})

func show_server(message:="",warn:=false):
	screen = "server"
	clear()
	reveal()
	heading("Server")
	say(message if message else "Your host can tell you this. Most players never need to change it.",warn)
	var current: Dictionary = net.profile.server()
	field("address","Address (name or IP)",false,current.get("address",""),120)
	field("port","Port",false,str(current.get("port",preload("res://protocol.gd").DEFAULT_PORT)),5)
	stack.add_child(button("Save",save_server,true))
	var options := [button("Back",show_login)]
	if net.profile.bundled:
		options.append(button("Use the packaged server",func():
			net.profile.use_bundled()
			net.refresh_server()
			show_login("Using "+server_line+".")))
	options.append(button("Forget saved identity",func():
		net.profile.forget(text_of("address"),int(text_of("port")))
		say("The next visit will trust this server again.")))
	row(options)
	focus.call_deferred(fields.address)

func save_server():
	var address := text_of("address")
	var port := int(text_of("port"))
	if address.is_empty() or " " in address or address.contains("/") or address.contains(":") and not address.is_valid_ip_address():
		return say("Enter a host name or IP address without a port.",true)
	if port<1024 or port>65535:
		return say("Ports are numbers from 1024 to 65535.",true)
	net.profile.set_server(address,port)
	net.refresh_server()
	show_login("Saved.")
	net.look()

func show_busy(message: String):
	screen = "busy"
	clear()
	reveal()
	heading("")
	say(message)
	row([button("Cancel",func(): net.cancel())])

# The server runs another version (client/updates.gd). What they are doing about it, or
# what the player can.
func show_update():
	var u = net.updates
	var splash = get_tree().root.get_node_or_null("Splash")
	if splash:
		splash.say("Version %s is here. The game closes now and opens again by itself." % u.to if u.state=="done" else "")
	if not u.state:
		# What they can do without couldn't be had. So they play as they are.
		if screen=="update" and not u.must:
			show_login()
		return
	var mine: String = u.Start.version()
	screen = "update"
	clear()
	reveal()
	heading("Version "+u.to)
	var page := button("Open the download page",func(): OS.shell_open(u.page(u.to)),true)
	var again := button("Try again",func(): u.afresh(),true)
	var leave := button("Back to sign in",func():
		u.stop()
		show_login())
	match u.state:
		"asking","fetching":
			say("The server has moved on, and so does your game. It fetches what has changed since %s." % mine)
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = 14
			for part in {"background":Color("0b1a17"),"fill":GOLD}:
				var box := StyleBoxFlat.new()
				box.bg_color = Color("0b1a17") if part=="background" else GOLD
				box.set_corner_radius_all(5)
				bar.add_theme_stylebox_override(part,box)
			stack.add_child(bar)
			fields["bar"] = bar
			var counted := label("",MUTED,13)
			counted.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stack.add_child(counted)
			fields["counted"] = counted
			count()
			row([button("Cancel",func():
				u.stop()
				show_login(("Your game stays at %s for now. The server needs %s." if u.must else "Your game stays at %s for now. You can play with it, and it fetches %s another time.") % [mine,u.to]))])
		"done":
			say("It’s here. Your game closes now and opens again by itself. If it doesn’t, open it as you always do.")
		"back":
			say("The server runs %s, and your game is already at %s. You can go back, and forward again whenever you like." % [u.to,mine])
			stack.add_child(button("Go back to "+u.to,func(): u.fetch(),true))
			row([leave])
		"store":
			var shop := shop_of(OS.get_name())
			say("The server has moved on to %s, and your game is still at %s. Get the new one in %s, with Update beside the game. If it isn’t there yet, %s is still looking at it: try again in a while." % [u.to,mine,shop.name,shop.by])
			stack.add_child(button("Open "+shop.name,func():
				if OS.shell_open(shop.link)!=OK:
					say("Open %s yourself, from the Home Screen. Update stands beside Thrice Owed there." % shop.name),true))
			row([leave])
		"same":
			say("The server and your game are both called %s, but one of them is newer than what was published. Ask your host about it." % mine,true)
			row([leave])
		"older":
			say("The server still runs %s, and your game is newer (%s). Ask your host to update it." % [u.to,mine],true)
			row([leave])
		"whole":
			say("This time too much has changed to fetch it piece by piece. Please download the whole game once more. Your account and your travelers are on the server, and stay there.")
			stack.add_child(page)
			row([leave])
		"broken":
			say("Your game couldn’t start with the update to %s, so it has gone back to %s. Fetch the update again, or download the whole game." % [u.to,mine],true)
			stack.add_child(again)
			stack.add_child(page)
			row([leave])
		"stuck":
			say(u.why,true)
			stack.add_child(again)
			stack.add_child(page)
			row([leave])
	for spare in [page,again,leave]:
		if not spare.is_inside_tree():
			spare.queue_free()

func count():
	var u = net.updates
	fields.bar.max_value = maxi(u.all,1)
	fields.bar.value = u.got
	fields.counted.text = "%s of %s" % [u.size(u.got),u.size(u.all)] if u.state=="fetching" else "Looking what has changed…"
	var splash = get_tree().root.get_node_or_null("Splash")
	if splash:
		splash.say("Fetching version %s  ·  %s" % [u.to,fields.counted.text] if u.state=="fetching" else "")

func show_characters(data: Dictionary,message:="",warn:=false):
	screen = "characters"
	characters = data.get("characters",[])
	limit = data.get("limit",4)
	account_title = data.get("account","")
	clear()
	reveal()
	heading(data.get("server",""))
	say(message if message else "Welcome, %s. Choose a traveler." % account_title,warn)
	var names := characters.map(func(c): return c.name)
	if chosen not in names:
		chosen = names[0] if names else ""
	for c in characters:
		stack.add_child(card(c))
	if characters:
		stack.add_child(button("Enter the world as "+chosen,func(): net.enter_character(chosen),true))
	if characters.size()<limit:
		stack.add_child(label("A new traveler starts aboard ship, on the way to %s." % preload("res://content.gd").names().places.tallowquay if characters else "Name your first traveler. Others will know you by it.",MUTED,13))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation",8)
		var edit := LineEdit.new()
		edit.placeholder_text = "Traveler’s name (2–16 letters)"
		edit.max_length = 16
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.custom_minimum_size.y = 34
		style(edit)
		edit.text_submitted.connect(func(_t): create())
		fields["name"] = edit
		h.add_child(edit)
		var make := button("Create",create,true)
		make.custom_minimum_size.x = 92
		h.add_child(make)
		stack.add_child(h)
	row([button("Sign out",func(): net.sign_out()),button("Server · "+server_line,show_server)])
	if not characters:
		focus.call_deferred(fields.name)

func create():
	var who := text_of("name").capitalize()
	if who.is_empty():
		if chosen:
			net.enter_character(chosen)
		return
	net.create_character(who)

func card(c: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(380,50)
	b.toggle_mode = true
	b.button_pressed = c.name==chosen
	b.focus_mode = Control.FOCUS_NONE
	style(b,Color("173b31") if c.name==chosen else Color("0b1a17"),GOLD if c.name==chosen else Color("5e5137"))
	b.text = "      "+c.name+"   ·   "+("Aboard the "+preload("res://content.gd").data("voyage").ship if c.get("aboard",false) else c.profession)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size",17)
	var swatches := Control.new()
	swatches.position = Vector2(10,10)
	swatches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var worn: Dictionary = c.get("worn",{})
	swatches.draw.connect(func():
		var i := 0
		for slot in ["Mantle","Shirt","Pants","Boots"]:
			var id = worn.get(slot,"")
			if id and Wardrobe.ITEMS.has(id):
				swatches.draw_rect(Rect2(0,i*7.5,14,6),Color(Wardrobe.ITEMS[id].color))
				i += 1
	)
	b.add_child(swatches)
	b.pressed.connect(func():
		if chosen==c.name:
			net.enter_character(c.name)
		else:
			chosen = c.name
			show_characters({"characters":characters,"limit":limit,"account":account_title,"server":net.server_name()}))
	return b
