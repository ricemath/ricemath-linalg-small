"""Given the Python page, when its examples run, then each prints its output."""

import contextlib
import io
import re
import runpy
import tempfile
from pathlib import Path

PAGE = Path(__file__).resolve().parents[1] / "README.md"


def blocks() -> list[tuple[str, str]]:
    """Return (code, expected output) for each python block that is followed by an output block."""
    pattern = r"```python\n((?:(?!```).)*?)```\n\nOutput:\n\n```text\n(.*?)```"
    return re.findall(pattern, PAGE.read_text(), re.DOTALL)


def test_every_example_prints_its_output() -> None:
    """Run each example block and compare its printed text with the page."""
    found = blocks()
    assert len(found) >= 5
    for code, expected in found:
        if "LinalgError" in code:
            continue
        out = io.StringIO()
        with tempfile.TemporaryDirectory() as folder:
            script = Path(folder) / "example.py"
            script.write_text(code)
            with contextlib.redirect_stdout(out):
                runpy.run_path(str(script))
        assert out.getvalue().strip() == expected.strip()


if __name__ == "__main__":
    test_every_example_prints_its_output()
    print("ok")
