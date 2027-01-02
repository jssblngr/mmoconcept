#!/bin/sh
# The part of tools/hosting.sh that happens on the pretend server, as root. One of:
#   nothing   updates that are refused, and change nothing
#   warned    players are told how long they have, and it can be called off
#   onwards   one that works, and going back
#   broken, forgets, falls    a new version that won't start, that loses somebody, and that
#             falls over soon after
#   copies    the backups, fetched from another computer
set -u
story=$1
dir=/opt/clearing
world=$dir/world-data
shelf=/srv/releases
said=/tmp/said
export CLEARING_RELEASES=http://127.0.0.1:8000 CLEARING_NOTICE=0
failed=0

check() {
    what=$1
    shift
    if "$@"; then echo "ok   $what"; else
        echo "FAIL $what"
        sed 's/^/       /' "$said" | tail -n 25
        failed=1
    fi
}
told() { grep -qF "$1" "$said"; }
runs() { systemctl is-active --quiet clearing && [ "$(cut -d' ' -f1 $dir/VERSION.txt)" = "$1" ]; }
pid() { systemctl show -p MainPID --value clearing; }
people() { (cd "$world" && cat accounts/*.json characters/*.json | sha256sum); }
update() { sh $dir/update.sh "$@" >"$said" 2>&1; }
admin() { runuser -u clearing -- $dir/admin.sh "$@" 2>/dev/null; }

# A release as tools/package.sh makes it, but for the program: that is the game from its
# source. KIND is what is the matter with it.
release() {
    version=$1
    kind=$2
    p="/tmp/make/Thrice Owed Server $version Linux"
    rm -rf /tmp/make
    mkdir -p "$p/native" "$shelf/download/v$version"
    cp /tools/packaging/server/*.sh /tools/packaging/server/clearing.service "$p/"
    for f in README NOTICES CREDITS; do echo "$version" >"$p/$f.txt"; done
    echo "$version" >"$p/native/part"
    echo "$version test" >"$p/VERSION.txt"
    cat >"$p/clearing-server" <<PROGRAM
#!/bin/sh
where="data=\$(dirname "\$(readlink -f "\$0")")/world-data"
serving=yes
for word in "\$@"; do
    case "\$word" in data=*) where="\$word" ;; admin) serving=no ;; esac
done
if [ \$serving = yes ]; then
    case $kind in
        broken) echo "I won't start"; exit 1 ;;
        forgets) rm -f "\${where#data=}"/characters/Botaa.json* ;;
        falls) (while sleep 1; do grep -q . "\${where#data=}/server.lock" && sleep 9 && kill -9 \$\$; done) & ;;
    esac
fi
if [ -d /package ]; then exec /package/clearing-server "\$@" "\$where"; fi
exec /godot --path /game "\$@" "\$where"
PROGRAM
    chmod 755 "$p"/*.sh "$p/clearing-server"
    name="ThriceOwedServer-$version-Linux-$(uname -m | sed 's/aarch64/arm64/').zip"
    (cd /tmp/make && zip -qr "$shelf/download/v$version/$name" .)
    (cd "$shelf/download/v$version" && sha256sum "$name" >SHA256SUMS.txt)
    case "$kind" in
        damaged) echo more >>"$shelf/download/v$version/$name" ;;
        huge) echo 900000000000000 >"$shelf/download/v$version/$name.size" ;;
    esac
}
mkdir -p $shelf
python3 /tools/hosting/serve.py $shelf 8000 &
release 1.0.0 good
echo 1.0.0 >$shelf/newest
for i in $(seq 1 20); do curl -fs -o /dev/null $CLEARING_RELEASES/newest && break; sleep .5; done

# ---------------------------------------------------------------- putting it there

umask 000           # a careless one must not leave the server open to change
sh /tools/packaging/server/update.sh >"$said" 2>&1
umask 022
check "a computer without a server gets the newest" runs 1.0.0
[ $failed = 0 ] || exit 1
check "only root can change the program" [ "$(find $dir -maxdepth 1 -perm /022 | wc -l)" = 0 ]
systemctl stop clearing
cp -r /world/accounts /world/characters $world/
chown -R clearing: $world
systemctl start clearing
for i in $(seq 1 120); do journalctl -u clearing -o cat -n 5 | grep -q "Type help" && break; sleep 1; done
admin status >"$said"
check "six people live there" told "6 accounts · 6 travelers"
was=$(people)
first=$(pid)

# ---------------------------------------------------------------- what changes nothing

if [ "$story" = nothing ]; then
release 0.9.0 good
release 1.0.1 damaged
release 1.0.2 huge
release 1.4.0 good
update
check "the newest already" told "1.0.0 is here already"
update 0.9.0
check "never to an older one" told "older than 1.0.0"
update 7.7.7
check "nor one that isn't there" told "There is no release 7.7.7"
update "1.0;id"
check "nor one that is no version" told "is not a version"
update 1.0.1
check "a damaged download" told "The download is damaged. Nothing has changed"
update 1.0.2
check "no room for it" told "Not enough room"
update undo yes
check "nothing to go back to" told "There is no version before"
check "all the while it went on" [ "$(pid)" = "$first" ]

chown root $world/backups
update 1.4.0
check "no update without a backup" told "No backup could be made, so nothing has changed"
chown clearing $world/backups
check "and it runs again" runs 1.0.0
fi

# ---------------------------------------------------------------- with people in it

if [ "$story" = warned ]; then
release 1.4.0 good
echo 1.4.0 >$shelf/newest
mkdir -p /tmp/crowd
XDG_DATA_HOME=/tmp/crowd /godot --headless --path /game -s tests/throng.gd -- play data=/tmp/crowd port=32732 many=2 way=crowd seconds=900 >/tmp/heard 2>&1 &
crowd=$!
for i in $(seq 1 60); do grep -q "2 of 2 in" /tmp/heard && break; sleep 1; done
heard() { cp /tmp/heard "$said"; told "Told: $1"; }
# A minute of these lasts three seconds.
export CLEARING_MINUTE=3; unset CLEARING_NOTICE
# begin WORD…: at a terminal of its own, until the players are told.
begin() {
    timeout 300 sh $dir/update.sh "$@" >/tmp/begun 2>&1 &
    terminal=$!
    for i in $(seq 1 120); do grep -q "They are told" /tmp/begun && [ -e $dir/.waiting ] && return; sleep .5; done
}
ended() { wait "$terminal"; cp /tmp/begun "$said"; }
update in
check "a time has to be said" told "Say how many minutes"
update in soon
check "  in minutes" told "Say how many minutes"
update cancel
check "nothing to call off" told "No update is going on"

begin in 40
kill -INT "$terminal"
ended
check "Ctrl+C calls it off" told "Called off, and they are told. Nothing has changed."
check "the players hear how long they have" heard "The server closes in 40 minutes for a new version."
check "  and that it isn't to be" heard "The server stays open after all."
begin in 50
sh $dir/update.sh cancel >"$said" 2>&1
check "so does cancel, from anywhere" told "Called off."
ended
check "  and the first one says so too" told "Called off, and they are told."
check "nobody was put out" [ "$(pid)" = "$first" ]
check "the download is cleared away" [ ! -e $dir/new ]

# The connection breaks while it waits.
begin 1.4.0 in 6
kill -HUP "$terminal"
wait "$terminal" 2>/dev/null
for i in $(seq 1 90); do flock -n $dir/.updating true && break; sleep 1; done
cp $dir/update.log "$said"
check "without the connection it goes on" runs 1.4.0
check "and has told them in between" heard "The server closes in 5 minutes for a new version."
check "  up to the last minute" heard "The server closes in 1 minute for a new version."
check "everybody is still there" sh -c "$(printf '[ %s = 6 ]' "$(find $world/characters -name '*.json' | wc -l)")"
kill $crowd; wait $crowd 2>/dev/null
update undo yes in 9
check "with nobody there it doesn't wait" told "Nobody is in the world"
check "  and goes back" runs 1.0.0
fi

# ---------------------------------------------------------------- what goes right

if [ "$story" = onwards ]; then
release 1.4.0 good
# One that fell over some time ago has nothing to do with the next version.
kill -9 "$first"
for i in $(seq 1 60); do [ "$(journalctl -u clearing -o cat | grep -c "Type help")" -ge 3 ] && break; sleep 1; done
check "after a crash it comes back by itself" [ "$(systemctl show -p NRestarts --value clearing)" -ge 1 ]
echo 1.4.0 >$shelf/newest
update
check "an update" runs 1.4.0
check "everybody is still there" [ "$(people)" = "$was" ]
check "all of it is new" [ "$(cat $dir/README.txt $dir/native/part | sort -u)" = 1.4.0 ]
check "the download is cleared away" [ ! -e $dir/new ]
admin invite 1 7 played-since >/dev/null
check "something is done in it" grep -q played-since $world/invites.json
update undo
check "going back asks first" told "Say: update.sh undo yes"
update undo yes
check "going back" runs 1.0.0
check "the world is as it was" sh -c "! grep -qs played-since $world/invites.json"
check "what was done since is set aside" grep -q played-since $world/replaced-*/invites.json
check "everybody is there again" [ "$(people)" = "$was" ]
update
check "and forward once more" runs 1.4.0
fi

# ---------------------------------------------------------------- what goes wrong

case "$story" in broken|forgets|falls)
    release 1.1.0 "$story"
    update 1.1.0
    if [ "$story" = forgets ]; then reason="fewer accounts or travelers"; else reason="did not come up"; fi
    check "the fault is noticed" told "$reason"
    check "the world is put back" told "Restored"
    check "and the host is told that it is" told "1.0.0 is running again, with the world as it was"
    check "the old one is back" runs 1.0.0
    check "with everybody as they were" [ "$(people)" = "$was" ]
    check "and it stays up" [ "$(systemctl show -p NRestarts --value clearing)" = 0 ] ;;
esac

# ---------------------------------------------------------------- copies elsewhere

if [ "$story" = copies ]; then
# The creator's own way into the server, which the copies don't use.
su mac -c 'mkdir -m 700 ~/.ssh && ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519 && ssh-keyscan 127.0.0.1 2>/dev/null >~/.ssh/known_hosts'
install -d -m 700 -o ubuntu -g ubuntu /home/ubuntu/.ssh
install -m 600 -o ubuntu -g ubuntu /home/mac/.ssh/id_ed25519.pub /home/ubuntu/.ssh/authorized_keys
mac() { su mac -c "$1" >"$said" 2>&1; }
copies=/home/mac/KettlewickBackups
key="/home/mac/.config/kettlewick-backups/key"
same() { [ "$(cd $copies && sha256sum world-*.zip)" = "$(cd $world/backups && sha256sum world-*.zip)" ]; }

mac "sh /tools/backup.sh"
check "it asks which server first" told "Say which server first"
mac "sh /tools/backup.sh server 'ubuntu@127.0.0.1 -oProxyCommand=id'"
check "and takes no options for an address" told "should look like"
mac "sh /tools/backup.sh server ubuntu@127.0.0.1"
check "the backups are fetched" same
check "only their owner can read them" [ "$(find $copies -perm /077 | wc -l)" = 0 ]
mac "sh /tools/backup.sh"
check "nothing twice" told "0 new."
some=$(ls $copies | head -n 1)
echo spoilt >"$copies/$some"
mac "sh /tools/backup.sh"
check "a spoilt copy is fetched again" same
rm "$world/backups/$some"
mac "sh /tools/backup.sh"
check "what the server throws away stays here" [ -f "$copies/$some" ]

ask="ssh -i $key -o IdentitiesOnly=yes -o BatchMode=yes clearing@127.0.0.1"
newest=$(ls $world/backups | tail -n 1)
for try in "" "id" "sh" "list; id" "get ../accounts/botaa.json" "get ../identity/server.key" "get $newest; id" "get $newest
id" "serve"; do
    mac "$ask '$try' 2>&1 | grep -v ^Pseudo-terminal"
    check "the key can't: $(printf '%s' "${try:-sign in}" | tr '\n' '|')" [ "$(cat "$said")" = "This key only fetches backups." ]
done
mac "echo 'ls' | sftp -i $key -o IdentitiesOnly=yes -o BatchMode=yes clearing@127.0.0.1"
check "the key can't: look at files" sh -c "! grep -q server.cfg $said"
mac "timeout 5 ssh -i $key -o IdentitiesOnly=yes -o BatchMode=yes -o ExitOnForwardFailure=yes -N -L 9999:127.0.0.1:8000 clearing@127.0.0.1 & sleep 2; curl -s -m 2 http://127.0.0.1:9999/newest"
check "the key can't: reach what is behind it" sh -c "! grep -q '1\.' $said"
sh $dir/copies.sh allow 'command="sh" ssh-ed25519 AAAA' >"$said" 2>&1
check "no key with conditions of its own" told "isn't a key"

# A server somebody else has taken over, which names a file where none should go.
cp $dir/copies.sh /tmp/copies.sh
printf '#!/bin/sh\ncase "$SSH_ORIGINAL_COMMAND" in list) echo "%s  ../../evil.zip"; echo "%s  world-20300101-000000-auto.zip" ;; *) echo x ;; esac\n' \
    "$(echo x | sha256sum | cut -d' ' -f1)" "$(echo y | sha256sum | cut -d' ' -f1)" >$dir/copies.sh
mac "sh /tools/backup.sh"
check "a name that leads elsewhere is left" [ ! -e /home/mac/evil.zip ]
check "what isn't what it should be is left" [ ! -e $copies/world-20300101-000000-auto.zip ]
check "and said" told "didn't arrive whole"
cp /tmp/copies.sh $dir/copies.sh

# On a Mac, as far as that can be tried without one.
mkdir /tmp/pretend
printf '#!/bin/sh\necho Darwin\n' >/tmp/pretend/uname
printf '#!/bin/sh\necho "$*" >>/tmp/launched\n' >/tmp/pretend/launchctl
printf '#!/bin/sh\necho "$*" >>/tmp/notified\n' >/tmp/pretend/osascript
chmod 755 /tmp/pretend/*
run="PATH=/tmp/pretend:\$PATH KETTLEWICK_WAIT=0"
lib="/home/mac/Library/Application Support/Kettlewick Backups"
mac "$run sh /tools/backup.sh server ubuntu@127.0.0.1 && $run sh /tools/backup.sh nightly"
check "every night from now on" grep -q "bootstrap gui/$(id -u mac) /home/mac/Library/LaunchAgents/kettlewick.backups.plist" /tmp/launched
python3 -c "import plistlib; print('\n'.join(plistlib.load(open('/home/mac/Library/LaunchAgents/kettlewick.backups.plist','rb'))['ProgramArguments']))" >/tmp/words 2>"$said"
check "what runs then is there" [ -f "$(sed -n 2p /tmp/words)" ]
rm $copies/world-*
mac "$run sh '$lib/backup.sh' night"
check "and fetches them" same
systemctl stop ssh.socket ssh
mac "$run sh '$lib/backup.sh' night"
check "a night without the server" told "Couldn't reach the server"
check "  isn't worth a word yet" [ ! -e /tmp/notified ]
find $copies -name 'world-*' -exec touch -d '5 days ago' {} +
mac "$run sh '$lib/backup.sh' night"
check "  but five are" grep -q "No new copy" /tmp/notified
systemctl start ssh.socket

# From a copy on that computer back to the server, as the host guide has it.
admin invite 1 7 after-the-copy >/dev/null
last=$(ls $copies | tail -n 1)
systemctl stop clearing
install -o clearing -m 600 "$copies/$last" "$world/backups/$last"
admin restore "$world/backups/$last" >"$said"
check "the world from a copy" told "Restored"
check "everybody is in it" [ "$(people)" = "$was" ]

# The server is lost, and only that computer's copies are left. A new one gets the world.
mine=$(cd "$world/identity" && cat ./* | sha256sum)
rm -rf "${world:?}"
install -d -m 700 -o clearing -g clearing "$world"
systemctl start clearing
began=$(journalctl -u clearing -o cat | grep -c "Type help")
for i in $(seq 1 120); do [ "$(journalctl -u clearing -o cat | grep -c "Type help")" -gt "$began" ] && break; sleep 1; done
check "a new server is a stranger" [ "$(cd "$world/identity" && cat ./* | sha256sum)" != "$mine" ]
systemctl stop clearing
install -o clearing -m 600 "$copies/$last" "$world/backups/$last"
admin restore "$world/backups/$last" >"$said"
check "until it has the world from a copy" [ "$(people)" = "$was" ]
check "and players' games know it again" [ "$(cd "$world/identity" && cat ./* | sha256sum)" = "$mine" ]
systemctl start clearing

sh $dir/copies.sh forget >/dev/null
mac "sh /tools/backup.sh"
check "the key can be taken away" told "Couldn't reach the server"
fi

exit $failed
