extends RefCounted

# Host-only administration. Reached from the server console, from files in
# admin/inbox (the admin tool while the server runs) or directly on the data
# directory while the server is stopped. Never exposed over the network: what a game
# master may do from inside the game is a short list of its own (gm.gd), and only `gm`
# here makes anybody one.

const Vault = preload("res://server/vault.gd")
const Protocol = preload("res://protocol.gd")
const Gaol = preload("res://server/gaol.gd")
# Not an answer: there will be one when it is done (host.gd answer).
const WHEN_DONE := "(when it is done)"
const Lucid = preload("res://server/lucid.gd")
const LyingFallow = preload("res://server/fallow.gd")
const EVERYONE := "Everyone"
const HELP := """Commands
  status                       Who is online and server details
  invite [uses] [days] [note]  Make an invitation code (default 1 use, 7 days)
  invites                      List unused invitation codes
  revoke CODE                  Cancel an invitation code
  accounts                     List accounts and their travelers
  recover ACCOUNT              One-time code to reset a password (24 hours)
  disable ACCOUNT / enable ACCOUNT
  gm [ACCOUNT] [off]           Make an account a game master, or end that. Alone: who is one
  kick NAME                    Sign a traveler out (they can return)
  jail NAME [TIME] [reason]    Put a traveler behind bars in the gaol at Fort Rostock: 30 is
                               minutes, 2h hours, 3d days (30 minutes if you don't say, 30 days
                               at most). Others can sit there with them
  solitary NAME [TIME] [reason]  The same, but alone in a shut cell
  free NAME                    Let them out again, back to where they were
  jailed                       Who is in the gaol, for how long and why
  say MESSAGE                  Notice to everyone online
  sail NAME                    Put a traveler back aboard ship, to choose again who they are
  reset-ranks NAME             Take back every rank of one traveler. The rest stays theirs
  reset-ranks everyone         The same for all of them (server stopped, backs up first)
  cloak NAME                   Make somebody look like a game master, or like themselves again
  weather                      The season, the sky and how much snow lies
  practice [NAME]              Set down a practice amber by a traveler, to try the draw
  backup                       Save everyone and write a backup now
  legacy                       Find 0.32–0.35 travelers on this computer
  import FILE ACCOUNT [Name]   Copy a legacy traveler onto an account
  restore FILE                 Replace world data from a backup (server stopped)
  stop                         Save everyone, back up and close the server"""

# Words separated by spaces; "double quotes" keep a path with spaces whole.
static func split_words(line: String) -> PackedStringArray:
	var words := PackedStringArray()
	var word := ""
	var quoted := false
	var started := false
	for c in line.strip_edges():
		if c=='"':
			quoted = not quoted
			started = true
		elif c==" " and not quoted:
			if started:
				words.append(word)
			word = ""
			started = false
		else:
			word += c
			started = true
	if started:
		words.append(word)
	return words

static func quote(text: String) -> String:
	return '"'+text+'"' if " " in text else text

# So that a traveller's record can be opened: whoever plays them is signed out, and
# told why. Returns what stands in the way, or "".
static func ashore(host,who: String,words: String) -> String:
	if host.by_character.has(who):
		var s = host.sessions[host.by_character[who]]
		host.close(s.peer,"kicked",words)
		host.release(s)
	return who+" is still in danger where they left. Try again in a moment." if host.world.people.has(who) else ""

static func at_sea(host,who: String) -> bool:
	return host.sessions.values().any(func(s): return s.passenger and s.passenger.who==who)

# Every traveller's ranks (wardrobe.gd forget_ranks), and first of all a backup.
static func forget_all(vault) -> String:
	var kept: String = vault.backup("ranks")
	if not kept:
		return "Backup failed. Nobody’s ranks were touched."
	var done := 0
	var none := 0
	var closed := []
	var reached := []
	for who in vault.owners:
		var book = opened(vault,who)
		if not book:
			closed.append(who)
			continue
		var some: bool = book.forget_ranks()
		if some and not book.save():
			closed.append(who)
			continue
		reached.append(who)
		done += int(some)
		none += int(not some)
	if not wake_empty(vault,reached):
		return "What they learned asleep could not be taken back. Try again. Everything as it was: "+vault.path(kept)
	var lines := ["Without ranks again: %d. Had none: %d." % [done,none],"Everything as it was: "+vault.path(kept)]
	if closed:
		lines.append("Could not be read or saved, and keep theirs: "+", ".join(closed))
	return "\n".join(lines)

# What they learned while a friend dreamt of them, and what has yet to settle in the
# Fallow, wait in a file of their own (server/lucid.gd), and would come back with them.
static func wake_empty(vault,names: Array) -> bool:
	var kept = vault.lucids()
	var some := false
	for who in names:
		some = kept is Dictionary and Lucid.emptied(kept.get("asleep"),who) or some
		some = kept is Dictionary and LyingFallow.emptied(kept.get("fallow"),who) or some
	return not some or vault.keep_lucids(kept)

# A traveller's own record, while nobody is playing them.
static func opened(vault,who: String):
	var book = preload("res://wardrobe.gd").new()
	return book if book.restore(vault.characters_dir()+who+".json") else null

# The gaol as it is now, or as it was left when the server stopped.
static func gaol_of(host,vault):
	if host!=null and host.started:
		return host.world.gaol
	var gaol := Gaol.new()
	gaol.restore(vault.gaol())
	return gaol

static func kept_gaol(host,vault,gaol) -> bool:
	gaol.changed = not vault.keep_gaol(gaol.record())
	return not gaol.changed

static func run(host,vault,line: String) -> String:
	var words := split_words(line)
	if words.is_empty():
		return ""
	var verb := words[0].to_lower()
	var rest := words.slice(1)
	var live: bool = host!=null and host.started
	match verb:
		"help","?":
			return HELP
		"status","who":
			var lines := ["%d accounts · %d travelers · %d invitations" % [vault.accounts.size(),vault.owners.size(),vault.invites.size()]]
			if live:
				lines.append("%d connected · %d in the world" % [host.sessions.size(),host.by_character.size()])
				lines.append(host.load_line())
				for who in host.by_character:
					var s = host.sessions.get(host.by_character[who])
					var rest_: float = host.world.gaol.left(s.account.id) if s else 0.0
					lines.append("  %s (%s)%s%s" % [who,s.account.name if s else "?"," · unseen" if host.world.hidden.has(who) else ""," · in the gaol, %s to go" % Gaol.lasting(rest_) if rest_>0 else ""])
			else:
				lines.append("Server not running.")
			return "\n".join(lines)
		"weather":
			return host.world.weather.describe() if live else "Server not running."
		"invite":
			var uses := int(rest[0]) if rest.size()>0 and rest[0].is_valid_int() else 1
			var days := float(rest[1]) if rest.size()>1 and rest[1].is_valid_float() else 7.0
			var note := " ".join(rest.slice(2))
			if uses<1 or uses>50 or days<=0 or days>365:
				return "Use 1–50 uses and up to 365 days."
			var code: String = vault.make_invite(uses,days,note)
			return "Invitation code: %s  (%d use%s, %d days)" % [code,uses,"" if uses==1 else "s",days]
		"invites":
			if vault.invites.is_empty():
				return "No unused invitation codes."
			var lines := []
			for code in vault.invites:
				var entry = vault.invites[code]
				lines.append("%s  %d left  expires %s  %s" % [code,entry.uses,Time.get_datetime_string_from_unix_time(int(entry.expires)),entry.note])
			return "\n".join(lines)
		"revoke":
			if rest.is_empty() or not vault.invites.has(Vault.clean_code(rest[0])):
				return "No such invitation."
			vault.invites.erase(Vault.clean_code(rest[0]))
			vault.save_invites()
			return "Revoked."
		"accounts":
			if vault.accounts.is_empty():
				return "No accounts yet."
			var lines := []
			for name in vault.accounts:
				var a = vault.accounts[name]
				lines.append("%s%s  travelers: %s  last sign-in: %s" % [name,(" (disabled)" if a.disabled else "")+(" (GM)" if a.get("gm")==true else ""),", ".join(vault.characters_of(a.id)),a.get("last_login","")])
			var orphans := []
			for who in vault.owners:
				if not vault.by_id.has(vault.owners[who]):
					orphans.append(who)
			if orphans:
				lines.append("Unowned archives: "+", ".join(orphans))
			return "\n".join(lines)
		"recover","reset":
			var account = vault.accounts.get(Vault.canonical(rest[0])) if rest else null
			if not account:
				return "No such account."
			return "Recovery code for %s: %s\nThey choose Forgot password at the gate and enter it within 24 hours." % [account.name,vault.make_recovery(account)]
		"disable","enable":
			var account = vault.accounts.get(Vault.canonical(rest[0])) if rest else null
			if not account:
				return "No such account."
			account.disabled = verb=="disable"
			if account.disabled:
				vault.revoke_tokens(account.name)
			vault.save_account(account)
			if live and not account.disabled:
				host.gm.kept_out.erase(account.id)
			if live and account.disabled:
				for s in host.sessions.values():
					if s.account.id==account.id:
						host.close(s.peer,"disabled","This account is paused. Contact your host.")
						host.release(s)
			return account.name+(" disabled." if account.disabled else " enabled.")
		"gm":
			if rest.is_empty():
				var names: Array = vault.accounts.keys().filter(func(n): return vault.accounts[n].get("gm")==true)
				return "Game masters: "+", ".join(names) if names else "Nobody is a game master."
			var account = vault.accounts.get(Vault.canonical(rest[0]))
			if not account:
				var of = vault.by_id.get(vault.owners.get(rest[0].capitalize(),""))
				return "No such account."+(" %s is a traveler of the account %s." % [rest[0].capitalize(),of if of is String else of.name] if of else "")
			if rest.size()>1 and rest[1].to_lower() not in ["on","off"]:
				return "Write gm ACCOUNT, or gm ACCOUNT off."
			var on: bool = rest.size()<2 or rest[1].to_lower()=="on"
			if on==(account.get("gm")==true):
				return account.name+(" is a game master already." if on else " is not a game master.")
			if on:
				account.gm = true
			else:
				account.erase("gm")
			var saved: bool = vault.save_account(account)
			if not saved and on:
				account.erase("gm")
				return "Could not save "+account.name+". Nothing has changed."
			if live:
				host.gm.changed(account)
				host.log_line("%s is %s game master" % [account.name,"now a" if on else "no longer a"])
			if not saved:
				return account.name+" is no longer a game master until the server restarts. It could not be saved."
			return account.name+(" is a game master now. In the game, Shift+F12 opens what they can do." if on else " is no longer a game master.")
		"kick":
			if not live:
				return "Server not running."
			var who := rest[0].capitalize() if rest else ""
			if not host.by_character.has(who):
				return who+" is not in the world."
			var s = host.sessions[host.by_character[who]]
			host.close(s.peer,"kicked","Your host signed you out. You can return shortly.")
			host.release(s)
			return "Signed out "+who+"."
		"jail","solitary":
			if rest.is_empty():
				return "%s NAME [TIME] [reason], for example: %s Mara 2h shouting at people" % [verb,verb]
			var who := rest[0].capitalize()
			if not vault.owners.has(who):
				return "No such traveler."
			var minutes := Gaol.USUAL
			var reason := rest.slice(1)
			if reason:
				# A word that begins like a number is meant as one.
				if Gaol.minutes_of(reason[0])>0:
					minutes = Gaol.minutes_of(reason[0])
					reason = reason.slice(1)
				elif reason[0].left(1).is_valid_int() or reason[0].left(1)=="-":
					return "How long is %s? Say 30 for minutes, 2h for hours or 3d for days." % reason[0]
			if minutes>Gaol.MOST:
				return "30 days at most. To keep somebody out for good: disable ACCOUNT."
			var why := " ".join(reason).strip_edges().left(120)
			var gaol = gaol_of(host,vault)
			var barred := verb=="jail"
			var cell: int = gaol.jail(vault.owners[who],who,minutes,why,"",barred)
			if not kept_gaol(host,vault,gaol):
				return "Could not save that."
			var line_ := "%s (%s) is %s for %s%s." % [who,vault.by_id.get(vault.owners[who],"?"),Gaol.manner(barred),Gaol.lasting(gaol.left(vault.owners[who])),"" if barred else ", in cell %d" % (cell+1)]
			if live:
				host.log_line("Gaol · "+line_+(" "+why if why else ""))
			return line_+("" if live and gaol.here(vault.owners[who]) else " They go in as soon as they are in the world.")+" It holds for every traveler on the account."
		"free","unjail":
			var who := rest[0].capitalize() if rest else ""
			if not vault.owners.has(who):
				return "No such traveler."
			var gaol = gaol_of(host,vault)
			if gaol.left(vault.owners[who])<=0:
				return who+" isn't in the gaol."
			gaol.release(vault.owners[who])
			if not kept_gaol(host,vault,gaol):
				return "Could not save that."
			if live:
				host.log_line("Gaol · %s is let out." % who)
			return who+" is free."
		"jailed","gaol":
			var gaol = gaol_of(host,vault)
			var lines := []
			for owner in gaol.held:
				if gaol.left(owner)>0:
					var s = gaol.held[owner]
					lines.append("%s (%s)  %s  %s to go%s%s" % [s.who,vault.by_id.get(owner,"?"),"behind bars" if s.barred else "solitary, cell %d" % (s.cell+1),Gaol.lasting(gaol.left(owner)),"  by "+s.by if s.by else "","  "+s.why if s.why else ""])
			return "\n".join(lines) if lines else "Nobody is in the gaol."
		"say","broadcast":
			if not live:
				return "Server not running."
			var text := " ".join(rest).strip_edges().left(160)
			for s in host.sessions.values():
				host.send(s.peer,Protocol.S_NOTICE,["host",text])
			return "Sent."
		"sail":
			var who := rest[0].capitalize() if rest else ""
			if not vault.owners.has(who):
				return "No such traveler."
			if live:
				var no := ashore(host,who,"Your host has found you a berth on the Marigold. Come back in to choose again who you are.")
				if no:
					return no
				if at_sea(host,who):
					return who+" is aboard already."
			var book = opened(vault,who)
			if not book or not book.sail_again():
				return who+" is aboard already." if book else "Could not read "+who+"."
			return who+" is aboard, in port, and can choose again." if book.save() else "Could not save "+who+"."
		"reset-ranks":
			var who := rest[0].capitalize() if rest.size()==1 else ""
			if who==EVERYONE:
				return "Stop the server first, then run it from the admin tool." if live else forget_all(vault)
			if not vault.owners.has(who):
				return "No such traveler. Say reset-ranks NAME, or reset-ranks everyone."
			if live:
				var no := ashore(host,who,"Your host has taken back your ranks. You can return at once.")
				if no:
					return no
				if at_sea(host,who):
					return who+" is at sea and has no ranks yet."
			var book = opened(vault,who)
			if not book:
				return "Could not read "+who+"."
			var some: bool = book.forget_ranks()
			if some and not book.save():
				return "Could not save "+who+"."
			if live:
				host.world.lucids.unlearn(who)
				host.keep_sky(true)
			elif not wake_empty(vault,[who]):
				return "What "+who+" learned asleep could not be taken back. Try again."
			return who+(" begins again without ranks." if some else " had no ranks.")
		"cloak":
			var who := rest[0].capitalize() if rest else ""
			if not vault.owners.has(who):
				return "No such traveler."
			var guest = host.world.people.get(who) if live else null
			var book = guest.book if guest else opened(vault,who)
			if not book:
				return "Could not read "+who+"."
			book.cloak(book.body not in book.VEILED)
			if not book.save():
				return "Could not save "+who+"."
			if guest:
				guest.changed = true
			return who+(" looks like a game master now." if book.body in book.VEILED else " is themselves again.")
		"practice":
			if not live:
				return "Server not running."
			if host.world.people.is_empty():
				return "Nobody is in the world."
			return host.world.draw.practice(rest[0].capitalize() if rest else host.world.people.keys()[0])
		"backup":
			if live:
				return host.ask_backup()
			var name: String = vault.backup("manual")
			return "Backup written: "+vault.path(name) if name else "Backup failed."
		"legacy":
			var lines := []
			for dir in ["user://friends-v1","user://shared-v1"]:
				for file in DirAccess.get_files_at(dir):
					if file.ends_with(".json"):
						lines.append(quote(ProjectSettings.globalize_path(dir+"/"+file)))
			if FileAccess.file_exists("user://clearing-v1.json"):
				lines.append(quote(ProjectSettings.globalize_path("user://clearing-v1.json"))+"  (solo F5 traveler, needs a name)")
			if lines.is_empty():
				return "No legacy travelers found under "+ProjectSettings.globalize_path("user://")+". Pass a full path to import."
			return "Legacy travelers (originals are never changed):\n  "+"\n  ".join(lines)+"\nCopy one onto an account with: import FILE ACCOUNT [Name]"
		"import":
			if rest.size()<2:
				return "import FILE ACCOUNT [Name]"
			var source: String = rest[0]
			var result: String = vault.import_character(source,rest[1],rest[2].capitalize() if rest.size()>2 else "")
			return result
		"restore":
			if live:
				return "Stop the server first, then run restore from the admin tool."
			if rest.is_empty():
				return "restore FILE"
			return vault.restore(rest[0])
		"stop","quit","shutdown":
			if not live:
				return "Server not running."
			host.shutdown("The server is closing. Your traveler is saved.")
			return "Saving and closing…"
	return "Unknown command. Type help."
