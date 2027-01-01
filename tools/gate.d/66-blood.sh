set -euo pipefail

step "Blood foundation: check, test and lint"
command -v blood >/dev/null 2>&1 || { printf 'MISSING TOOL: blood\n' >&2; exit 1; }
python3 - <<'PY'
from pathlib import Path
import shutil
source = Path('blood')
work = Path('target/blood/work')
if work.exists():
    shutil.rmtree(work)
shutil.copytree(source, work, ignore=shutil.ignore_patterns('.blood'))
PY
(
    cd target/blood/work
    ulimit -v 8388608
    export BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1
    nice -n 10 blood check
    nice -n 10 blood test
    nice -n 10 blood lint
)
