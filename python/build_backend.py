"""Build a platform wheel with the C library, using only standard library tools.

Run this module from the repository to make a wheel without a build frontend.
The PEP 517 entry point also works with an offline frontend.
"""

from __future__ import annotations

import base64
import csv
import hashlib
import io
import re
import shutil
import subprocess
import sys
import sysconfig
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
NAME = "pyrmathlinalgsmall"


def _version() -> str:
    """Check the package version against the Rust package without TOML dependencies."""
    versions = []
    paths = [HERE / "pyproject.toml"]
    if (ROOT / "Cargo.toml").is_file():
        paths.append(ROOT / "Cargo.toml")
    for path in paths:
        match = re.search(r'^version = "([^"]+)"$', path.read_text(), re.MULTILINE)
        if match is None:
            message = "Missing package version"
            raise ValueError(message)
        versions.append(match.group(1))
    if len(set(versions)) != 1:
        message = "Python and Rust versions differ"
        raise ValueError(message)
    return versions[0]


def _library() -> Path:
    """Use the staged native library, or build it offline with Cargo."""
    if sys.platform == "win32":
        name = "ricemath_linalg_small_capi.dll"
    elif sys.platform == "darwin":
        name = "libricemath_linalg_small_capi.dylib"
    else:
        name = "libricemath_linalg_small_capi.so"
    staged = HERE / NAME / "_lib" / name
    if staged.is_file():
        return staged
    cargo = shutil.which("cargo")
    if cargo is None:
        message = "cargo is missing. Stage the C library in pyrmathlinalgsmall/_lib/."
        raise FileNotFoundError(message)
    subprocess.run(
        [
            "/cargo",
            "build",
            "--offline",
            "--locked",
            "-j",
            "2",
            "--release",
            "-p",
            "ricemath-linalg-small-capi",
            "--target-dir",
            "target",
        ],
        # Select the resolved executable; argv[0] is only a fixed program label.
        executable=cargo,
        cwd=ROOT,
        check=True,
    )
    return ROOT / "target/release" / name


def build_wheel(
    wheel_directory: str,
    config_settings: dict[str, str] | None = None,
    metadata_directory: str | None = None,
) -> str:
    """Write a wheel with Python sources, type marker, licences, and native library."""
    del config_settings, metadata_directory
    version = _version()
    library = _library()
    platform = sysconfig.get_platform().replace("-", "_").replace(".", "_")
    tag = "py3-none-" + platform
    filename = f"{NAME}-{version}-{tag}.whl"
    info = f"{NAME}-{version}.dist-info"
    payload = {
        f"{NAME}/{name}": (HERE / NAME / name).read_bytes()
        for name in ("__init__.py", "_native.py", "assistant.json", "py.typed")
    }
    payload[f"{NAME}/_lib/{library.name}"] = library.read_bytes()
    for name in ("LICENSE-MIT", "LICENSE-APACHE", "NOTICE"):
        payload[f"{info}/licenses/{name}"] = (HERE / name).read_bytes()
    payload[f"{info}/METADATA"] = (
        f"Metadata-Version: 2.4\nName: {NAME}\nVersion: {version}\n"
        "Summary: Exact small integer linear algebra through the C library\n"
        "Requires-Python: >=3.10\nLicense-Expression: MIT OR Apache-2.0\n"
        "License-File: LICENSE-MIT\nLicense-File: LICENSE-APACHE\nLicense-File: NOTICE\n"
        "Description-Content-Type: text/markdown\n\n" + (HERE / "README.md").read_text()
    ).encode()
    payload[f"{info}/WHEEL"] = (
        f"Wheel-Version: 1.0\nGenerator: pyrmathlinalgsmall\nRoot-Is-Purelib: false\nTag: {tag}\n"
    ).encode()
    record = io.StringIO(newline="")
    writer = csv.writer(record, lineterminator="\n")
    for name, data in sorted(payload.items()):
        digest = base64.urlsafe_b64encode(hashlib.sha256(data).digest()).rstrip(b"=").decode()
        writer.writerow((name, "sha256=" + digest, str(len(data))))
    writer.writerow((f"{info}/RECORD", "", ""))
    payload[f"{info}/RECORD"] = record.getvalue().encode()
    destination = Path(wheel_directory)
    destination.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(destination / filename, "w", zipfile.ZIP_DEFLATED) as wheel:
        for name, data in sorted(payload.items()):
            wheel.writestr(name, data)
    return filename


if __name__ == "__main__":
    directory = sys.argv[1] if len(sys.argv) > 1 else str(ROOT / "target/python-wheel")
    print(build_wheel(str(Path(directory).resolve())))
