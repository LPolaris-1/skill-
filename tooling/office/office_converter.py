"""Small shared LibreOffice conversion entrypoint for Codex tools."""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path


SOFFICE_CANDIDATES = (
    Path(r"D:\libreoffice\program\soffice.exe"),
    Path(r"C:\Program Files\LibreOffice\program\soffice.exe"),
)


def find_soffice() -> Path:
    for candidate in SOFFICE_CANDIDATES:
        if candidate.is_file():
            return candidate
    raise FileNotFoundError(
        "LibreOffice not found. Expected D:\\libreoffice\\program\\soffice.exe."
    )


def convert(input_path: Path, output_dir: Path, output_format: str) -> Path:
    soffice = find_soffice()
    input_path = input_path.resolve()
    output_dir = output_dir.resolve()
    output_dir.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix="codex-lo-") as profile:
        profile_uri = Path(profile).resolve().as_uri()
        command = [
            str(soffice),
            "--headless",
            "--nologo",
            "--nodefault",
            "--nofirststartwizard",
            f"-env:UserInstallation={profile_uri}",
            "--convert-to",
            output_format,
            "--outdir",
            str(output_dir),
            str(input_path),
        ]
        result = subprocess.run(command, capture_output=True, text=True)

    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or result.stdout.strip())

    expected = output_dir / f"{input_path.stem}.{output_format.split(':', 1)[0]}"
    if not expected.exists():
        raise RuntimeError(
            "LibreOffice exited successfully but the expected output was not created. "
            f"stdout={result.stdout.strip()!r} stderr={result.stderr.strip()!r}"
        )
    return expected


def main() -> int:
    parser = argparse.ArgumentParser(description="Convert Office files with LibreOffice")
    parser.add_argument("input", type=Path)
    parser.add_argument("--output-dir", type=Path, default=None)
    parser.add_argument("--to", dest="output_format", default="pdf")
    args = parser.parse_args()

    if not args.input.is_file():
        parser.error(f"input file does not exist: {args.input}")
    output_dir = args.output_dir or args.input.parent
    try:
        result = convert(args.input, output_dir, args.output_format)
    except Exception as exc:  # concise CLI error, no traceback for normal use
        print(f"soffice-convert: {exc}", file=sys.stderr)
        return 1
    print(result)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
