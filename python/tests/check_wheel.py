"""Check wheel contents and run tests using only its extracted package."""

from __future__ import annotations

import base64
import csv
import hashlib
import io
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def main() -> int:
    """Given a wheel, verify its records and replay tests without source imports."""
    wheels = list((ROOT / "target/python-wheel").glob("*.whl"))
    if len(wheels) != 1:
        message = "Expected exactly one wheel in target/python-wheel"
        raise ValueError(message)
    with zipfile.ZipFile(wheels[0]) as wheel, tempfile.TemporaryDirectory() as directory:
        record_name = next(name for name in wheel.namelist() if name.endswith("/RECORD"))
        for name, digest, size in csv.reader(io.StringIO(wheel.read(record_name).decode())):
            if name == record_name:
                continue
            data = wheel.read(name)
            actual = base64.urlsafe_b64encode(hashlib.sha256(data).digest()).rstrip(b"=").decode()
            assert digest == "sha256=" + actual
            assert len(data) == int(size)
        assert any(name.endswith("/py.typed") for name in wheel.namelist())
        assert any(name.endswith("/licenses/LICENSE-MIT") for name in wheel.namelist())
        assert any(name.endswith("/licenses/LICENSE-APACHE") for name in wheel.namelist())
        assert any(name.endswith("/licenses/NOTICE") for name in wheel.namelist())
        assert any(name.endswith((".so", ".dylib", ".dll")) for name in wheel.namelist())
        # Only files made by the local backend are extracted to this temporary directory.
        for name in wheel.namelist():
            target = Path(directory) / name
            assert target.resolve().is_relative_to(Path(directory).resolve())
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(wheel.read(name))
        sys.path.insert(0, directory)
        suite = unittest.defaultTestLoader.discover(str(ROOT / "python/tests"), "test_*.py")
        result = unittest.TextTestRunner(verbosity=2).run(suite)
        sys.path.pop(0)
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    raise SystemExit(main())
