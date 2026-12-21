"""Build script for creating a standalone Windows executable."""

from __future__ import annotations

import os
import shutil
import sys
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent
DIST_DIR = PROJECT_ROOT / "dist"
BUILD_DIR = PROJECT_ROOT / "build"
SCRIPTS_SRC = PROJECT_ROOT / "scripts"


def _on_rm_error(func, path, exc_info):
    # Ignore locked log files; PyInstaller rebuild will replace the EXE.
    try:
        p = Path(path)
        if p.suffix.lower() in {".log"} or p.parent.name.lower() == "logs":
            return
    except Exception:
        pass
    raise exc_info[1]


def clean() -> None:
    # Clean build artifacts; be tolerant of a running dist EXE/log.
    if BUILD_DIR.exists():
        try:
            shutil.rmtree(BUILD_DIR, onerror=_on_rm_error)
        except Exception as e:
            print(f"Warning: could not fully clean {BUILD_DIR}: {e}", file=sys.stderr)
    if DIST_DIR.exists():
        exe = DIST_DIR / ("ScriptLauncher.exe" if os.name == "nt" else "ScriptLauncher")
        if exe.exists():
            try:
                exe.unlink()
            except Exception as e:
                print(
                    f"Warning: cannot replace {exe} (close ScriptLauncher and retry): {e}",
                    file=sys.stderr,
                )
        try:
            shutil.rmtree(DIST_DIR, onerror=_on_rm_error)
        except Exception as e:
            print(f"Warning: could not fully clean {DIST_DIR}: {e}", file=sys.stderr)


def build() -> None:
    import customtkinter
    import PyInstaller.__main__

    print("Building Script Launcher executable...")
    ctk_path = os.path.dirname(customtkinter.__file__)
    sep = ";" if os.name == "nt" else ":"
    icon = PROJECT_ROOT / "assets" / "icon.ico"

    args = [
        str(PROJECT_ROOT / "script_launcher.py"),
        "--name=ScriptLauncher",
        "--onefile",
        "--windowed",
        f"--distpath={DIST_DIR}",
        f"--workpath={BUILD_DIR}",
        "--clean",
        "--noconfirm",
        f"--add-data={ctk_path}{sep}customtkinter/",
        "--hidden-import=loguru",
        "--hidden-import=watchdog",
        "--hidden-import=watchdog.observers",
        "--hidden-import=watchdog.events",
        "--hidden-import=customtkinter",
        "--hidden-import=PIL",
        "--hidden-import=PIL._tkinter_finder",
        "--hidden-import=packaging",
    ]
    if icon.is_file():
        args.append(f"--icon={icon}")
    PyInstaller.__main__.run(args)


def stage_scripts() -> None:
    target = DIST_DIR / "scripts"
    if target.exists():
        shutil.rmtree(target)
    if SCRIPTS_SRC.exists():
        shutil.copytree(SCRIPTS_SRC, target)
        print(f"Copied scripts folder to {target}")
    else:
        target.mkdir(parents=True, exist_ok=True)
        print(f"Created empty scripts folder at {target}")


def main() -> None:
    clean()
    build()
    stage_scripts()
    exe = DIST_DIR / ("ScriptLauncher.exe" if os.name == "nt" else "ScriptLauncher")
    print("\nBuild complete.")
    print("Executable:", exe)
    print("Scripts:   ", DIST_DIR / "scripts")
    if not exe.exists():
        print("Warning: executable was not found at the expected path.", file=sys.stderr)
        raise SystemExit(1)


if __name__ == "__main__":
    main()
