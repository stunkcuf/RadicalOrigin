"""Export the playtest launcher without putting the invite in version control."""
from pathlib import Path
import argparse
import os
import shutil
import subprocess
import tempfile
import re


def build(invite, destination):
    code = invite.read_text().strip()
    if not re.fullmatch("[a-f0-9]{64}", code):
        raise ValueError("Missing playtest invitation")
    source = Path(__file__).resolve().parents[1]/"launcher"
    destination = destination.resolve()
    if destination.exists():
        raise FileExistsError(destination)
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)/"client"
        shutil.copytree(source, folder, ignore=shutil.ignore_patterns(".godot"))
        script = folder/"boot.gd"
        template = script.read_text()
        if template.count('const INVITE=""') != 1:
            raise ValueError("Missing invitation placeholder")
        script.write_text(template.replace('const INVITE=""', f'const INVITE="{code}"'))
        env = dict(os.environ, XDG_CONFIG_HOME=tmp, XDG_CACHE_HOME=tmp)
        subprocess.run(["godot", "--headless", "--path", folder, "--export-release",
                        "Windows Desktop", destination], check=True, env=env,
                       stdout=subprocess.DEVNULL)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("invite", type=Path)
    parser.add_argument("destination", type=Path)
    build(**vars(parser.parse_args()))
