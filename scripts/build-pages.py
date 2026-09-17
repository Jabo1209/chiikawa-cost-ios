"""Build the public Pages artifact from repository secrets without logging values."""

import json
import os
from pathlib import Path
import shutil
import sys


def main():
    names = {
        "clientId": "GOOGLE_CLIENT_ID",
        "apiKey": "GOOGLE_API_KEY",
        "projectNumber": "GOOGLE_PROJECT_NUMBER",
    }
    config = {key: os.environ.get(name, "").strip() for key, name in names.items()}
    missing = [names[key] for key, value in config.items() if not value]
    if missing:
        sys.exit("Missing GitHub repository secrets: " + ", ".join(missing))
    if not config["clientId"].endswith(".apps.googleusercontent.com"):
        sys.exit("GOOGLE_CLIENT_ID must be a Google OAuth web client ID.")
    if not config["projectNumber"].isascii() or not config["projectNumber"].isdigit():
        sys.exit("GOOGLE_PROJECT_NUMBER must be the numeric project number.")

    root = Path(__file__).resolve().parent.parent
    site = root / "_site"
    site.mkdir(exist_ok=True)
    # Publish only website files; personal workbooks and credentials stay out.
    for name in ["index.html", "敗家紀錄_Excel直存版.html", "google-sheets.js"]:
        shutil.copyfile(root / name, site / name)
    (site / "google-config.js").write_text(
        "// Generated public browser configuration.\n"
        "window.GOOGLE_SHEETS_CONFIG = " + json.dumps(config, ensure_ascii=False) + ";\n",
        encoding="utf-8",
    )
    (site / ".nojekyll").touch()
    print("Website built successfully; Google configuration values were not logged.")


if __name__ == "__main__":
    main()
