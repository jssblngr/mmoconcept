extends Node

# Admin tool: `<game> --headless -- admin [data=DIR] [command ...]`.
# boot.gd opens admin.tscn for this, so no world is built.
# With a running server it passes each command through admin/inbox and
# prints the reply. With the server stopped it works on the files directly.
# Without a command it reads commands until a blank line or end of input.

const Host = preload("res://server/host.gd")
const Vault = preload("res://server/vault.gd")
const Admin = preload("res://server/admin.gd")
const Settings = preload("res://server/settings.gd")

func _ready():
	if get_tree().current_scene==self:
		start(OS.get_cmdline_user_args())

func start(args):
	var root := Host.default_root("dev" in args)
	var words := []
	for arg in args:
		if arg.begins_with("data="):
			root = arg.trim_prefix("data=")
		elif arg not in ["admin","dev"]:
			words.append(Admin.quote(arg))
	var vault = Vault.new(root)
	if vault.prepare():
		printerr("Cannot use "+ProjectSettings.globalize_path(root))
		get_tree().quit(1)
		return
	print("World data: "+ProjectSettings.globalize_path(vault.root))
	var lines := []
	if words:
		lines.append(" ".join(words))
	await get_tree().process_frame
	var interactive := lines.is_empty()
	while true:
		if interactive:
			printraw("admin> ")
			var line := OS.read_string_from_stdin(4096).strip_edges()
			if line.is_empty() or line in ["exit","quit","q"]:
				break
			lines = [line]
		for line in lines:
			print(await execute(vault,line))
		if not interactive:
			break
	get_tree().quit()

func execute(vault,line: String) -> String:
	if vault.holder():
		var id := "%d-%d" % [Time.get_ticks_msec(),randi()%100000]
		var out := FileAccess.open(vault.path("admin/inbox/"+id+".tmp"),FileAccess.WRITE)
		out.store_string(line)
		out.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(vault.path("admin/inbox/"+id+".tmp")),ProjectSettings.globalize_path(vault.path("admin/inbox/"+id+".cmd")))
		var reply_path: String = vault.path("admin/outbox/"+id+".out")
		var command: String = ProjectSettings.globalize_path(vault.path("admin/inbox/"+id+".cmd"))
		var taken := false
		var waited := 0
		while waited<200 or taken and vault.holder():
			await get_tree().create_timer(.05).timeout
			waited += 1
			if FileAccess.file_exists(reply_path):
				var text := FileAccess.get_file_as_string(reply_path)
				DirAccess.remove_absolute(ProjectSettings.globalize_path(reply_path))
				return text
			taken = not FileAccess.file_exists(command)
			# A server that is only busy still gets to it. Nobody waits for that
			# here, and it had better not happen when nobody expects it any more.
			if waited>=200 and not taken:
				if DirAccess.remove_absolute(command)==OK:
					return "The server is running but too busy to answer. Nothing was done. Try again in a moment."
				taken = true
		return "The server has stopped without an answer."
	if not vault.acquire():
		return "Another process holds the world data."
	vault.hold()
	var problem: String = vault.load_all()
	var settings = Settings.new()
	if not problem:
		problem = settings.load_from(vault.path("server.cfg"))
	var reply := problem
	if not problem:
		vault.iterations = settings.values.password_iterations
		reply = Admin.run(null,vault,line)
	vault.release()
	return reply
