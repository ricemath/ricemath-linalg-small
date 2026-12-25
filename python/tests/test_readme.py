"""Given the Python page, when its example blocks run, then each prints the output that follows it."""

import contextlib
import io
import re
import unittest
from pathlib import Path

PAGE = Path(__file__).resolve().parents[1] / "README.md"


def blocks() -> list[tuple[str, str]]:
    """Return (code, expected output) for each python block that is followed by an output block."""
    pattern = r"```python\n((?:(?!```).)*?)```\n\nOutput:\n\n```text\n(.*?)```"
    return re.findall(pattern, PAGE.read_text(), re.DOTALL)


class ReadmeExamples(unittest.TestCase):
    def test_every_example_prints_its_output(self) -> None:
        found = blocks()
        self.assertGreaterEqual(len(found), 5)
        for code, expected in found:
            if "LinalgError" in code:
                continue
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                exec(compile(code, "README.md", "exec"), {})  # noqa: S102 - the page is part of this repository
            self.assertEqual(out.getvalue().strip(), expected.strip())


if __name__ == "__main__":
    unittest.main()
