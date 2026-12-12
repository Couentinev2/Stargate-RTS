extends "res://tests/sgc_visit.gd"
## Exercise real UI nodes in both locales without writing to user settings.
const Catalog=preload("res://scripts/ui/expedition_translation.gd")
var _seen: Dictionary={}
var _sample: FileAccess
var _format:=RegEx.create_from_string("%[-+.0-9]*[sdfi%]")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa/logs"))
	_checks()
	if not GameState.headless:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa/screenshots"))
		_sample=FileAccess.open("res://qa/logs/lang-displayed.txt",FileAccess.WRITE)
		await _screen_test()
		_sample.close()
		w.queue_free()
		await get_tree().process_frame
	print("Bilingual ",checks," checks / ",fails," failures")
	get_tree().quit(1 if fails else 0)

func _checks() -> void:
	Settings.set_language("en",false)
	check(tr("Unités entraînées")=="Units trained","English menu")
	check(tr("La route du naquadah")!="La route du naquadah","convoy mission")
	check(tr("NIVEAU 28")=="LEVEL 28","dynamic count")
	check(tr("ÉQUIPE SG-1    [F9]")=="TEAM SG-1    [F9]","SG-1 panel")
	check(tr("Terre")=="Earth" and UiTheme.world_name("earth")=="Terre","world key independent of presentation")
	check(tr("Défense  ·  Terre  ·  27 s   [O]")=="Defense  ·  Earth  ·  27 s   [O]","dynamic title with nested name")
	check(tr("ÉCO [F8]")=="ECO [F8]","key binding preserved")
	check(tr("DESTINATION DE L’ÉQUIPE (4)")=="TEAM DESTINATION (4)","capitalized dial title")
	check(tr("Sous contrôle goa’uld · P3R-636: +30 naquadah/min (anciennes mines goa’ulds)")=="Under Goa’uld control · P3R-636: +30 naquadah/min (former Goa’uld mines)","planetary income details")
	check(tr("Nouvelle adresse · Chulak")=="New address · Chulak","discovery notification")
	check(tr("Formation · Ligne")=="Formation · Line","formation name")
	var output:=FileAccess.open("res://qa/logs/lang-formats.txt",FileAccess.WRITE)
	for code: String in ["fr","en"]:
		Settings.set_language(code,false)
		var templates:=0
		var errors:=0
		for filename: String in Catalog.FILES:
			var map: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/"+filename+".json"))
			check(not map.is_empty(),code+" "+filename)
			for fr: String in map:
				var key:=fr if code=="en" else str(map[fr])
				var target:=str(map[fr]) if code=="en" else fr
				if tr(key)!=target:
					errors+=1
					output.store_line(code+" INCONSISTENT "+key+" => "+tr(key)+" expected "+target)
				if "%" not in key: continue
				if not _format.search(key): continue
				var formatted:=_fill(key)
				var expected:=_fill(target)
				templates+=1
				if tr(formatted)!=expected:
					errors+=1
					output.store_line(code+" TEMPLATE "+formatted+" => "+tr(formatted)+" expected "+expected)
		check(errors==0 and templates>300,code+" translations including %d dynamic templates"%templates)
	output.close()
	Settings.set_language("fr",false)
	check(tr("Earth")=="Terre" and tr("Terre")=="Terre","French and legacy English")
	check(tr("MENU PRINCIPAL")=="MENU PRINCIPAL","no fallback from French")
	check(tr("Abydos")=="Abydos","proper names intact")

func _fill(s:String) -> String:
	var out:=""
	var start:=0
	for m in _format.search_all(s):
		out+=s.substr(start,m.get_start()-start)
		var suffix:=m.get_string().right(1)
		out+="Abydos" if suffix=="s" else ("%" if suffix=="%" else "12")
		start=m.get_end()
	return out+s.substr(start)

func _record(n: Node) -> void:
	var list: Array[String]=[]
	if n is Label or n is Button or n is Label3D: list.append(n.text)
	if n is Control: list.append(n.tooltip_text)
	for v in list:
		if v.is_empty() or _seen.has(v): continue
		_seen[v]=true
		_sample.store_line(JSON.stringify([v,tr(v)]))
	for child in n.get_children(): _record(child)

func _take(id: String,n: Node) -> void:
	await shot("lang_"+id)
	if Settings.language=="en": _record(n)

func _screen_test() -> void:
	Settings._config_path="user://qa-language-%s.cfg"%OS.get_process_id()
	var cf:=ConfigFile.new()
	cf.set_value("s","graphics",3)
	cf.save(Settings._config_path)
	var screen:=TitleScreen.new()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.setup(func() -> void: pass,func(_s: String) -> void: pass,"")
	await _take("title_fr",screen)
	check(screen._languages.size.x<300,"compact language selector")
	screen.get_node("Languages/EN").pressed.emit()
	await _take("title_en",screen)
	check(cf.load(Settings._config_path)==OK and cf.get_value("s","language","")=="en" and cf.get_value("s","graphics",0)==3,"language saved without changing graphics")
	var select:=screen.find_child("Language",true,false) as OptionButton
	check(select!=null and select.selected==1,"language picker synchronized")
	screen._show(screen.find_child("Settings",true,false))
	await _take("settings",screen)
	screen.free()
	boot()
	for i in 4: await get_tree().process_frame
	w._second()
	var h: Hud=w.hud
	var ids:=w.orion.available(z)
	check(ids.size()==4,"team ready")
	w.controller.select(ids)
	h._refresh()
	await _take("hud",h)
	for u: Unit in z.units:
		if u.type_id=="engineer":
			w.controller.select([u])
			w.controller.menu="build"
			h._refresh()
			await _take("construction",h)
			break
	w.controller.select(ids)
	h.missions.open()
	await _take("mission",h)
	h.missions.close()
	GameState.discover("chulak",GameState.STAGE_SCOUTED,"",false)
	GameState.discover("abydos",GameState.STAGE_SCOUTED,"",false)
	w.freight.tick(.5)
	h.open_dial_dialog("Destination de l’équipe (4)",func(_dest: String) -> void: pass,ids)
	h.dial.phase_button.button_pressed=true
	await _take("dial",h)
	h.dial.close()
	h.galaxy.open()
	h.galaxy.selected="chulak"
	h.galaxy._refresh()
	await _take("atlas",h)
	h.galaxy.close()
	h.tech.open()
	await _take("tech",h)
	h.tech.close()
	h.economy.open()
	await _take("economy",h)
	h.economy.close()
	h.archive.open()
	await _take("archive",h)
	h.archive.close()
	h.menus.toggle_pause()
	h.menus.pause_panel.hide()
	h.menus.help_panel.show()
	await _take("help",h)
	h.menus.help_panel.hide()
	h.menus.settings_panel.show()
	var picker:=h.menus.settings_panel.find_child("Language",true,false) as OptionButton
	picker.item_selected.emit(0)
	check(cf.load(Settings._config_path)==OK and cf.get_value("s","language","")=="fr","in-game preference saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings._config_path))
	Settings._config_path=Settings.PATH
	await _take("pause_fr",h)
	check(h.menus.settings_panel.find_child("Language",true,false).selected==0,"live toggle without restart")
	h.menus.settings_panel.hide()
	h.menus.pause_panel.show()
	h.menus.toggle_pause()
	await _take("hud_fr",h)
	check(w.orion.available(z)==ids,"unchanged units")
	Settings.set_language("en",false)
	h.briefing._start()
	h.briefing.t=6.
	await _take("intro",h)
	h.briefing.finish()
	h.tour.start()
	await _take("visit",h)
	h.tour.finish()
	for zone: PlanetZone in w.zone_list: _record(zone)
