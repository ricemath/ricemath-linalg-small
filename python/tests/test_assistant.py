"""Check the assistant data that the package carries."""

from __future__ import annotations

import json
import unittest
from importlib import resources
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


class AssistantTests(unittest.TestCase):
    """Given the package, the assistant data is there and equals the document copy."""

    def test_package_data_equals_document(self) -> None:
        """Given the package, when assistant.json opens, then it equals the document."""
        data = resources.files("pyrmathlinalgsmall").joinpath("assistant.json").read_bytes()
        assert data == (ROOT / "docs/assistant/functions.json").read_bytes()
        names = [entry["function"] for entry in json.loads(data)["functions"]]
        assert names == sorted(names)


if __name__ == "__main__":
    unittest.main()
