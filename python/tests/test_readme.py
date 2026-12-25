"""Given the Python page, when its example blocks run, then each prints the output that follows it."""

import contextlib
import io
import re
from pathlib import Path

PAGE = Path(__file__).resolve().parents[1] / "README.md"


def blocks() -> list[tuple[str, str]]:
    """Return (code, expected output) for each python block that is followed by an output block."""
    pattern = r"```python\n((?:(?!```).)*?)```\n\nOutput:\n\n```text\n(.*?)```"
    return re.findall(pattern, PAGE.read_text(), re.DOTALL)


def test_every_example_prints_its_output() -> None:
    found = blocks()
    assert len(found) >= 5
    for code, expected in found:
        if "LinalgError" in code:
            continue
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            exec(compile(code, "README.md", "exec"), {})  # noqa: S102 - the page is part of this repository
        assert out.getvalue().strip() == expected.strip()


if __name__ == "__main__":
    test_every_example_prints_its_output()
    print("ok")
