# Writes the license notices of the running Godot build, including its
# third-party components, so every package carries the exact text.
#   godot --headless -s ../tools/packaging/notices.gd -- OUTPUT_FILE
extends SceneTree

func _init():
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Give an output file")
		quit(1)
		return
	var lines := PackedStringArray()
	lines.append("The Clearing playtest build")
	lines.append("Game code, artwork and writing: original project work. No public license is granted.")
	lines.append("The traveler head derives from the MakeHuman hm08 base mesh, dedicated to CC0 1.0 (see docs/traveler.md).")
	lines.append("")
	lines.append("This program uses the Godot Engine %s (https://godotengine.org)." % Engine.get_version_info().string)
	lines.append("")
	lines.append(Engine.get_license_text())
	lines.append("")
	lines.append("== Godot Engine third-party components ==")
	for entry in Engine.get_copyright_info():
		lines.append("")
		lines.append(entry.name)
		for part in entry.parts:
			for holder in part.copyright:
				lines.append("  Copyright (c) "+holder)
			lines.append("  License: "+part.license)
	lines.append("")
	lines.append("== License texts ==")
	var licenses := Engine.get_license_info()
	for key in licenses:
		lines.append("")
		lines.append("---- "+key+" ----")
		lines.append(licenses[key])
	var out := FileAccess.open(args[0],FileAccess.WRITE)
	out.store_string("\n".join(lines)+"\n")
	out.close()
	quit()
