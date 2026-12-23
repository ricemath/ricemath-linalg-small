"""Check offline builds with staged libraries and the portable Cargo fallback."""

from __future__ import annotations

import importlib.util
import shutil
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("build_backend", ROOT / "python/build_backend.py")
assert SPEC is not None
assert SPEC.loader is not None
backend = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(backend)


def library_name() -> str:
    """Return the native library filename for this platform."""
    if sys.platform == "win32":
        return "ricemath_linalg_small_capi.dll"
    if sys.platform == "darwin":
        return "libricemath_linalg_small_capi.dylib"
    return "libricemath_linalg_small_capi.so"


class BuildBackendTests(unittest.TestCase):
    """Prove staged builds, fallback arguments, and standalone wheel loading."""

    def test_staged_library_does_not_start_cargo(self) -> None:
        """Given a staged library, building a wheel includes it without Cargo."""
        with tempfile.TemporaryDirectory() as directory:
            here = Path(directory) / "python"
            shutil.copytree(
                ROOT / "python", here, ignore=shutil.ignore_patterns("__pycache__", "_lib")
            )
            staged = here / backend.NAME / "_lib" / library_name()
            staged.parent.mkdir(exist_ok=True)
            staged.write_bytes(b"staged library")
            (staged.parent / "other-platform.dll").write_bytes(b"unused library")
            with (
                patch.object(backend, "HERE", here),
                patch.object(backend, "ROOT", ROOT),
                patch.object(backend.subprocess, "run") as run,
                patch.object(shutil, "which") as which,
            ):
                filename = backend.build_wheel(directory)
            run.assert_not_called()
            which.assert_not_called()
            with zipfile.ZipFile(Path(directory) / filename) as wheel:
                assert wheel.read(f"{backend.NAME}/_lib/{staged.name}") == b"staged library"
                libraries = [
                    name for name in wheel.namelist() if name.endswith((".so", ".dll", ".dylib"))
                ]
                assert libraries == [f"{backend.NAME}/_lib/{staged.name}"]

    def test_cargo_fallback_arguments(self) -> None:
        """Given no staged library, Cargo is found and gets the present arguments."""
        with tempfile.TemporaryDirectory() as directory:
            here = Path(directory) / "python"
            shutil.copytree(
                ROOT / "python", here, ignore=shutil.ignore_patterns("__pycache__", "_lib")
            )
            with (
                patch.object(backend, "HERE", here),
                patch.object(Path, "read_bytes", return_value=b"library"),
                patch.object(shutil, "which", return_value="/resolved/cargo") as which,
                patch.object(backend.subprocess, "run") as run,
            ):
                backend.build_wheel(directory)
            which.assert_called_once_with("cargo")
            run.assert_called_once_with(
                [
                    "/cargo", "build", "--offline", "--locked", "-j", "2",
                    "--release", "-p", "ricemath-linalg-small-capi", "--target-dir", "target",
                ],
                executable="/resolved/cargo",
                cwd=ROOT,
                check=True,
            )

    def test_missing_cargo_is_clear(self) -> None:
        """Given no staged library or Cargo, the build reports the missing tool."""
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.object(backend, "HERE", Path(directory)),
            patch.object(shutil, "which", return_value=None),
            patch.object(backend, "_version", return_value="0.0.0"),
        ):
            message = ""
            try:
                backend.build_wheel(directory)
            except FileNotFoundError as error:
                message = str(error)
            assert "cargo" in message

    def test_staged_copy_wheel_works_alone(self) -> None:
        """Given only a staged Python copy, its wheel holds one library and works alone."""
        library = ROOT / "target/release" / library_name()
        if not library.is_file():
            with tempfile.TemporaryDirectory() as directory:
                backend.build_wheel(directory)
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory)
            here = folder / "source/python"
            shutil.copytree(
                ROOT / "python", here, ignore=shutil.ignore_patterns("__pycache__", "_lib")
            )
            staged = here / backend.NAME / "_lib" / library.name
            staged.parent.mkdir(exist_ok=True)
            shutil.copyfile(library, staged)
            with (
                patch.object(backend, "HERE", here),
                patch.object(backend, "ROOT", here.parent),
                patch.object(backend.subprocess, "run") as run,
            ):
                filename = backend.build_wheel(str(folder / "wheels"))
            run.assert_not_called()
            empty = folder / "empty"
            empty.mkdir()
            with zipfile.ZipFile(folder / "wheels" / filename) as wheel:
                libraries = [
                    name for name in wheel.namelist() if name.endswith((".so", ".dll", ".dylib"))
                ]
                assert libraries == [f"{backend.NAME}/_lib/{library.name}"]
                wheel.extractall(empty)  # The archive was made here by the backend.
            staged.unlink()
            # A stale library beside the module must not override the _lib/ copy.
            (empty / backend.NAME / library.name).write_bytes(b"invalid library")
            subprocess.run(
                ["/python", "-I", "-c", (
                    "import sys; from pathlib import Path; sys.path.insert(0, str(Path.cwd())); "
                    "import pyrmathlinalgsmall as api; "
                    "assert api.determinant([3, 8, 4, 6], n=2) == -14; "
                    "assert Path(api.native.LIBRARY._name).parent == "
                    "Path.cwd() / 'pyrmathlinalgsmall/_lib'"
                )],
                executable=sys.executable,
                cwd=empty,
                check=True,
            )

    def test_missing_library_is_clear(self) -> None:
        """Given a package with no library, import reports the missing C library."""
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory)
            shutil.copytree(ROOT / "python" / backend.NAME, folder / backend.NAME,
                            ignore=shutil.ignore_patterns("_lib", "*.so", "*.dll", "*.dylib"))
            result = subprocess.run(
                ["/python", "-I", "-c", (
                    "import sys; from pathlib import Path; sys.path.insert(0, str(Path.cwd())); "
                    "import pyrmathlinalgsmall"
                )],
                executable=sys.executable,
                cwd=folder,
                capture_output=True,
                text=True,
                check=False,
            )
            assert result.returncode != 0
            assert "Packaged C library is missing" in result.stderr
