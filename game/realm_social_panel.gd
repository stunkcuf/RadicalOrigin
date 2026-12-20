extends PanelContainer
## Compact recent chat, expandable into a scrollable native text composer.
## Input is plain text only; no BBCode, links or external chat persistence.
const Social=preload("res://realm_social.gd")
var log:RichTextLabel
var composer:HBoxContainer
var field:LineEdit
var mode:Label
var status:Label
var cached:Array=[]

static func bounds(view:Vector2,editing:bool)->Rect2:
	var width:=minf(514.0 if editing else 365.0,view.x-36)
	var height:=196.0 if editing else 82.0
	var left:=18.0 if view.x>=1050 else (view.x-width)*.5
	return Rect2(left,maxf(12,view.y-133-height),width,height)

func _ready():
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#132331",.95)
	style.border_color=Color("#466775")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left=9
	style.content_margin_right=9
	style.content_margin_top=7
	style.content_margin_bottom=7
	add_theme_stylebox_override("panel",style)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var column:=VBoxContainer.new()
	column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation",4)
	add_child(column)
	log=RichTextLabel.new()
	log.name="ChatHistory"
	log.bbcode_enabled=false
	log.scroll_following=true
	log.fit_content=false
	log.size_flags_vertical=Control.SIZE_EXPAND_FILL
	log.add_theme_font_size_override("normal_font_size",14)
	log.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_child(log)
	composer=HBoxContainer.new()
	composer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_child(composer)
	mode=Label.new()
	mode.add_theme_color_override("font_color",Color("#efcb90"))
	mode.add_theme_font_size_override("font_size",13)
	composer.add_child(mode)
	field=LineEdit.new()
	field.name="ChatComposer"
	field.max_length=Social.MAX_TEXT
	field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	field.placeholder_text="Message • Enter to send"
	field.add_theme_font_size_override("font_size",14)
	composer.add_child(field)
	status=Label.new()
	status.add_theme_font_size_override("font_size",12)
	status.add_theme_color_override("font_color",Color.WHITE)
	column.add_child(status)
	hide()

func update_panel(view:Vector2,records:Array,editing:bool,realm:bool,channel:int,allowed:bool,note:String,meet_supported:=false):
	var area:=bounds(view,editing)
	composer.visible=editing
	status.visible=editing or not note.is_empty()
	status.text=note if not note.is_empty() else "Tab channel  •  Enter send  •  Esc cancel" if realm else "Enter send  •  Esc cancel"
	field.placeholder_text="Message or /meet • Enter to send" if meet_supported else "Message • Enter to send"
	mode.text="REALM" if channel==Social.REALM else "ZONE" if realm else "PARTY"
	log.mouse_filter=Control.MOUSE_FILTER_STOP if editing else Control.MOUSE_FILTER_IGNORE
	mouse_filter=Control.MOUSE_FILTER_STOP if editing else Control.MOUSE_FILTER_IGNORE
	var shown:Array=[]
	var now:=Time.get_ticks_msec()
	for entry in records:
		if editing or now-int(entry.received)<=int(Social.CHAT_LIFETIME*1000): shown.append(entry)
	if not editing and shown.size()>3: shown=shown.slice(-3)
	var note_only:=not editing and shown.is_empty() and not note.is_empty()
	log.visible=not note_only
	if note_only:
		area.position.y+=area.size.y-36.
		area.size.y=36.
		area.size.x=minf(300.,area.size.x)
		if view.x<1050: area.position.x=(view.x-area.size.x)*.5
	status.modulate=Color("#b5ffea") if note_only else Color("#aac1cd")
	position=area.position
	size=area.size
	if shown!=cached:
		cached=shown.duplicate(true)
		log.clear()
		for i in range(shown.size()):
			var entry:Dictionary=shown[i]
			if i>0: log.add_text("\n")
			log.push_color(Color("#efcb90") if entry.channel==Social.REALM else Color("#81ded8"))
			log.add_text("["+Social.caption(entry,realm)+"] "+str(entry.name)+": ")
			log.pop()
			log.add_text(str(entry.text))
		log.scroll_to_line(maxi(0,log.get_line_count()-1))
	visible=allowed and (editing or not shown.is_empty() or not note.is_empty())
