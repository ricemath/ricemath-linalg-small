set -euo pipefail

step "Blood native packages, fresh tests and Rust reference replay"
have blood || { printf 'MISSING TOOL: blood\n' >&2; exit 1; }
node tools/test_blood_gate.mjs
node tools/test_blood_bench.mjs
python3 -I tools/check_blood.py --self-test
python3 - <<'PY'
from pathlib import Path
import shutil
work = Path('target/blood')
if work.exists():
    shutil.rmtree(work)
work.mkdir(parents=True)
shutil.copytree('blood', work / 'work', ignore=shutil.ignore_patterns('.blood'))
PY
cargo run --offline --locked --quiet --example blood_table > target/blood/table.tsv
(
    cd target/blood/work
    ulimit -v 8388608
    export BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1
    nice -n 10 blood check
    nice -n 10 blood check bench
)
(
    cd target/blood/work
    ulimit -v 8388608
    BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood test 2>&1
) | python3 -I tools/check_blood.py --summary -
(
    cd target/blood/work
    ulimit -v 8388608
    export BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1
    nice -n 10 blood lint
    nice -n 10 blood build example.main -o ../example
    nice -n 10 ../example > ../example.txt
    nice -n 10 blood build check.main -o ../replay
    nice -n 10 ../replay ../table.tsv
)
python3 -I tools/check_blood.py --example-output target/blood/example.txt
python3 - <<'PY'
from pathlib import Path
folder = Path('target/blood')
rows = (folder / 'table.tsv').read_text().splitlines(keepends=True)
changed = rows.copy()
fields = changed[0].rstrip('\n').split('\t')
fields[-1] = str(int(fields[-1]) ^ 1)
changed[0] = '\t'.join(fields) + '\n'
unknown = rows.copy()
unknown[0] = 'unknown' + unknown[0][unknown[0].index('\t'):]
for name, lines in (
    ('removed', rows[1:]), ('duplicate', rows + [rows[0]]), ('changed', changed),
    ('unknown', unknown), ('missing-function', [r for r in rows if not r.startswith('solve\t')]),
):
    (folder / (name + '.tsv')).write_text(''.join(lines))
PY
for table in removed duplicate changed unknown missing-function; do
    if output=$(
        cd target/blood/work
        ulimit -v 8388608
        BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 ../replay "../$table.tsv" 2>&1
    ); then
        printf 'ERROR: Blood replay accepted %s\n' "$table" >&2
        exit 1
    fi
    last=${output##*$'\n'}
    case "$last" in
        'ERROR: the Blood functions and the table'*) ;;
        *) printf 'ERROR: Blood replay missed its error for %s: %s\n' "$table" "$output" >&2; exit 1 ;;
    esac
done
printf 'Blood replay rejected all five corrupt tables\n'
