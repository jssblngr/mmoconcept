#!/bin/sh
# Try rules that are only a proposal (docs/classes.md, docs/arms.md) on a copy
# of the game.
#
#   sh tools/trial.sh today evening
#   sh tools/trial.sh proposed edge
#   sh tools/trial.sh '{"base":0.8,"kindling":true}' outing Frosk
#
#   sh tools/trial.sh today weapons
#   sh tools/trial.sh today dagger Halfling
#   sh tools/trial.sh proposed climb Healer Minou 0 20 50
#   sh tools/trial.sh today climb Fighter renewal 100 150
#   sh tools/trial.sh proposed climb three 100
#
# The words are those of spirit.gd, arms.gd, arts.gd and climb.gd, and a people if you like. Needs
# Godot 4.7.2 on PATH or in GODOT. Takes about a minute. The game itself is
# never touched: trial.patch holds the rules that are only an experiment.
#   base      Spirit a second for somebody untrained
#   heal      Health a second for a new healer
#   spend     Spirit a second while mending, until it is as cheap as today
#   kindling  begin with the combined lesson
#   after     what mending after a fight pays, of a lesson
#   give      Health a second out of your own once Spirit is gone
#   give_cost and what each costs you
#   quiet     seconds until Spirit returns
#   cold      the healer has just used a Moon art
#   cold_base Spirit a second while cold, if not the same as base
#   own       Spirit for each Health a healer mends of their own, 1.6 today
#   nobody    no healer at all (edge)
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
case "${1:-}" in
    today) rules='{}' ;;
    proposed) rules='{"base":0.8,"heal":2,"spend":6,"kindling":true,"after":0.67,"give":5,"give_cost":1.5}' ;;
    cold) rules='{"base":0.8,"heal":2,"spend":6,"kindling":true,"after":0.67,"give":5,"give_cost":1.5,"cold":true}' ;;
    '{'*) rules="$1" ;;
    *) sed -n '2,/^set -eu/p' "$0" | sed '$d'; exit 2 ;;
esac
name="$1"; shift
copy="$(mktemp -d /tmp/trial.XXXXXXXX)"
trap 'rm -rf "$copy"' EXIT
mkdir "$copy/game"
# Rules, words and land. No pictures, sounds or models: nothing here is drawn.
(cd "$here/../game" && find . -type f \( -name '*.gd' -o -name '*.uid' -o -name '*.json' -o -name '*.gdshader*' -o -name '*.tres' -o -name '*.tscn' -o -name project.godot -o -path './world/*' \) -print0 | tar cf - --null -T -) | tar xf - -C "$copy/game"
patch -s -d "$copy" -p1 < "$here/trial.patch"
export NAME="$name" SPIRIT="$rules" PEOPLES="$here/peoples.json"
XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"; export XDG_DATA_HOME
script=spirit.gd
case " $* " in *" dagger "*|*" weapons "*) script=arms.gd ;; *" answer "*|*" flank "*|*" collect "*) script=arts.gd ;; *" climb "*) script=climb.gd ;; esac
cd "$copy/game" && "${GODOT:-godot}" --headless -s "$here/$script" -- "$@"
