# Runs headless suites side by side, each with storage of its own: sh tools/suites.sh "$PWD" OUTDIR JOBS clothes guise ...
# The clothes suite always ends with a few harmless "RID allocations" lines. FAIL and SCRIPT ERROR are the ones that count.
d=$1; o=$2; j=$3; shift 3; mkdir -p $o
printf '%s\n' "$@" | xargs -P$j -I{} sh -c 'export XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX); cd '$d'/game; s=$(date +%s); timeout 500 godot --headless -s tests/{}.gd > '$o'/{}.log 2>&1; r=$?; echo "{} exit=$r $(($(date +%s)-s))s errors=$(grep -c "SCRIPT ERROR\|^ERROR\|FAIL" '$o'/{}.log) $(tail -1 '$o'/{}.log | cut -c1-90)"'
