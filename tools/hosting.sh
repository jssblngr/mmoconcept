#!/bin/sh
# What a host does to a rented server, on a pretend one: Ubuntu with systemd and SSH, in
# Docker. Puts a server there, updates it, has updates go wrong in every way we could think
# of, goes back, and fetches the backups from "another computer" (tools/hosting/inside.sh).
#   sh tools/hosting.sh [STORY…]    all seven, or only these (inside.sh says what each is)
# GAME=/path/to/an/imported/game takes the game from there and not from this checkout.
# PACKAGE=/path/to/extracted/linux/server/folder runs that server, which starts sooner.
set -eu
cd "$(dirname "$0")/.."
command -v docker >/dev/null && docker info >/dev/null 2>&1 || { echo "FAIL this needs Docker running"; exit 1; }
game=$(cd "${GAME:-game}" && pwd)
godot=$(readlink -f "$(command -v "${GODOT:-godot}")")
work=$(mktemp -d /tmp/shared.XXXXXXXX)
box=kettlewick-hosting-$$
stories="${*:-nothing warned onwards broken forgets falls copies}"
trap 'for story in $stories; do docker rm -f "$box-$story" >/dev/null 2>&1 || true; done' EXIT
trap 'exit 1' INT TERM
# Where a proxy stands between this computer and the internet, Docker has to be told.
docker build -q --network host ${HTTP_PROXY:+--build-arg "http_proxy=$HTTP_PROXY"} ${HTTPS_PROXY:+--build-arg "https_proxy=$HTTPS_PROXY"} \
    -t kettlewick-hosting tools/hosting >"$work/image.log" 2>&1 || { cat "$work/image.log"; echo "FAIL the pretend computer"; exit 1; }
# Six people to look after.
mkdir "$work/world"
(cd "$game" && XDG_DATA_HOME="$work" "$godot" --headless -s tests/throng.gd -- prepare "data=$work/world" many=6 way=crowd) 2>&1 | grep -E "^Prepared"
chmod -R a+rX "$work"
package=${PACKAGE:+$(cd "$PACKAGE" && pwd)}
# Seven stories that don't need each other, each on a computer of its own.
tell() {
    docker run -d --name "$box-$1" --privileged --cgroupns=host -v /sys/fs/cgroup:/sys/fs/cgroup:rw --tmpfs /run --tmpfs /run/lock \
        -v "$PWD/tools:/tools:ro" -v "$game:/game:ro" -v "$godot:/godot:ro" -v "$work/world:/world:ro" \
        ${package:+-v "$package:/package:ro"} kettlewick-hosting >/dev/null
    for i in $(seq 1 30); do
        case "$(docker exec "$box-$1" systemctl is-system-running 2>/dev/null || true)" in running|degraded) break ;; esac
        [ "$i" != 30 ] || { echo "FAIL the pretend computer didn't start"; return 1; }
        sleep 1
    done
    docker exec "$box-$1" sh /tools/hosting/inside.sh "$1"
}
for story in $stories; do
    (tell "$story" >"$work/$story.log" 2>&1 && echo fine >"$work/$story.fine") &
done
wait
status=0
for story in $stories; do
    echo "== $story"
    cat "$work/$story.log"
    [ -f "$work/$story.fine" ] || status=1
done
exit $status
