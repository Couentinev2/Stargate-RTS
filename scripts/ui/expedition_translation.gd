extends Translation
## Source text stays in its original language in game state and saved games.
## Godot re-translates Label, Label3D, buttons and tooltips on locale changes.
## Dynamic messages use the same catalog as their static components.
const FILES := ["lang_data","lang_world","lang_orders","lang_ui"]
const CACHE_LIMIT := 3072
var _exact: Dictionary={}
var _phrases: Dictionary={}
var _formats: Dictionary={}
var _unindexed: Array[Dictionary]=[]
var _word:=RegEx.create_from_string("[\\p{L}\\p{N}]+")
var _placeholder:=RegEx.create_from_string("%[-+.0-9]*[sdfi%]")
var _cache: Dictionary={}

func configure(lang: String) -> void:
	locale=lang
	for file: String in FILES:
		var path:="res://data/"+file+".json"
		if not FileAccess.file_exists(path): continue
		var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
		for fr: String in data:
			var en: String=data[fr]
			var a:=fr if lang=="en" else en
			var b:=en if lang=="en" else fr
			_add(a,b)
			# Help paragraphs and tooltips are often joined at runtime.
			var lines:=a.split("\n")
			var output:=b.split("\n")
			if lines.size()>1 and lines.size()==output.size():
				for i in lines.size():
					_add(lines[i],output[i])
	if lang=="fr":
		# Legacy English status codes such as "Road" and "Blocked" also
		# appear outside the command card.
		const French=preload("res://scripts/ui/french.gd")
		for code: String in French.TERMS:
			if not _exact.has(code): _add(code,French.TERMS[code])
	# Joined titles and suffixes can also appear as standalone fields.
	for source: String in _exact.keys():
		var target: String=_exact[source]
		var field:=_field_name(source)
		if not field.is_empty() and field!=source and not _exact.has(field):
			_add(field,_field_name(target))
	var keys:=_exact.keys()
	keys.sort_custom(func(a: String,b: String)->bool: return a.length()>b.length())
	for source: String in keys:
		if source!=source.strip_edges(): continue
		var plain:=_placeholder.sub(source," ",true)
		var words:=_word.search_all(plain)
		if plain!=source:
			var compiled:=_compile_format(source,_exact[source])
			if compiled.is_empty(): continue
			var anchor:=""
			for word in words:
				var fragment:=word.get_string()
				if fragment.length()<=anchor.length(): continue
				if source.contains(fragment+"%"): continue
				anchor=fragment
			if anchor.is_empty():
				_unindexed.append(compiled)
			else:
				if not _formats.has(anchor): _formats[anchor]=[]
				_formats[anchor].append(compiled)
		elif source.length()>1 and not words.is_empty() and words[0].get_start()==0:
			var first:=words[0].get_string()
			if not _phrases.has(first): _phrases[first]=[]
			_phrases[first].append(source)

func _field_name(field: String) -> String:
	return field.strip_edges().trim_prefix("·").trim_suffix("·").trim_suffix(":").strip_edges()

func _add(a: String,b: String) -> void:
	if a.strip_edges().is_empty() or a==b: return
	_exact[a]=b
	a=a.strip_edges()
	b=b.strip_edges()
	_exact[a]=b
	var upper:=_upper_template(a)
	if not _exact.has(upper): _exact[upper]=_upper_template(b)

func _upper_template(s: String) -> String:
	var pos:=0
	var output:=""
	for m: RegExMatch in _placeholder.search_all(s):
		output+=s.substr(pos,m.get_start()-pos).to_upper()+m.get_string()
		pos=m.get_end()
	return output+s.substr(pos).to_upper()

func _escape(literal: String) -> String:
	var escaped:=""
	for c in literal.replace("%%","%"):
		if c in "\\.*+?()[]{}^$|": escaped+="\\"
		escaped+=c
	return escaped

func _compile_format(source: String, target: String) -> Dictionary:
	var rx:="^"
	var pos:=0
	var count:=0
	for mark: RegExMatch in _placeholder.search_all(source):
		if mark.get_string()=="%%": continue
		rx+=_escape(source.substr(pos,mark.get_start()-pos))
		rx+="(.*?)" if mark.get_string().ends_with("s") else "([-+0-9.,]+)"
		pos=mark.get_end()
		count+=1
	if count==0: return {}
	rx+=_escape(source.substr(pos))+"$"
	var parts:=PackedStringArray()
	pos=0
	for mark: RegExMatch in _placeholder.search_all(target):
		if mark.get_string()=="%%": continue
		parts.append(target.substr(pos,mark.get_start()-pos).replace("%%","%"))
		pos=mark.get_end()
	parts.append(target.substr(pos).replace("%%","%"))
	if parts.size()!=count+1:
		push_warning("Inconsistent translation placeholders in "+source)
		return {}
	return {"rx":RegEx.create_from_string(rx),"parts":parts,"score":source.length()-count*2}

func _get_message(src: StringName, _context: StringName) -> StringName:
	# Return untranslated text explicitly to avoid falling back from FR to EN.
	return StringName(render(String(src)))

func render(s: String, depth:=0) -> String:
	if _exact.has(s): return _exact[s]
	if s.is_empty() or depth>5: return s
	if _cache.has(s): return _cache[s]
	var output:=_translate_composite(s,depth)
	if _cache.size()>=CACHE_LIMIT: _cache.clear()
	_cache[s]=output
	return output

func _translate_composite(s: String, depth: int) -> String:
	var clean:=s.strip_edges()
	if clean.is_empty(): return s
	if s!=clean: return s.replace(clean,render(clean,depth+1))
	if "\n" in s:
		var lines:=s.split("\n")
		for i in lines.size(): lines[i]=render(lines[i],depth+1)
		return "\n".join(lines)
	if s.begins_with("-  "): return "-  "+render(s.substr(3),depth+1)
	var words:=_word.search_all(s)
	# Index templates by a fixed word, so an updating timer only visits
	# templates related to its message, never the whole dictionary.
	var best: RegExMatch
	var score:=-1
	var parts: PackedStringArray
	# A short form such as “Sector %s” may match an entire alert. Prefer
	# the most specific full template, regardless of the order of its words.
	for i in range(-1,words.size()):
		var rules: Array
		if i<0:
			rules=_unindexed
		else:
			var anchor:=words[i].get_string()
			if not _formats.has(anchor): continue
			rules=_formats[anchor]
		for rule: Dictionary in rules:
			if rule.score<=score: continue
			var result: RegExMatch=rule.rx.search(s)
			if not result: continue
			best=result
			score=rule.score
			parts=rule.parts
	if best:
		var translated:=parts[0]
		for i in range(1,parts.size()):
			translated+=render(best.get_string(i),depth+1)+parts[i]
		return translated
	if s.begins_with("(") and s.ends_with(")"):
		return "("+render(s.substr(1,s.length()-2),depth+1)+")"
	if s.ends_with(" (blockaded)") or s.ends_with(" (sous blocus)"):
		var split:=s.rfind(" (")
		return render(s.left(split),depth+1)+render(s.substr(split),depth+1)
	for sep: String in [" · "," • ","  /  ","   |   ",": "]:
		if s.contains(sep):
			var pieces:=s.split(sep)
			for i in pieces.size(): pieces[i]=render(pieces[i],depth+1)
			return sep.join(pieces)
	# A HUD line may combine a unit name, world name, status and controls.
	# Match longest whole phrases without translating a replacement twice.
	var cursor:=0
	var output:=""
	for i in words.size():
		var pos:=words[i].get_start()
		if pos<cursor: continue
		var first:=words[i].get_string()
		if not _phrases.has(first): continue
		for phrase: String in _phrases[first]:
			var stop:=pos+phrase.length()
			if stop>s.length() or s.substr(pos,phrase.length())!=phrase: continue
			if stop<s.length() and _word.search(s,stop,stop+1)!=null: continue
			output+=s.substr(cursor,pos-cursor)+str(_exact[phrase])
			cursor=stop
			break
	return output+s.substr(cursor)
