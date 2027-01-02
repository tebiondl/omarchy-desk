#!/usr/bin/env python3
"""Folio action for a single selected directory."""
import itertools
import json
import os
from pathlib import Path
import sys


def create(paths):
    if len(paths) != 1 or not Path(paths[0]).is_dir():
        return {"error": "Select one folder."}
    folder = Path(paths[0])
    spanish = os.environ.get("FOLIO_LANGUAGE", "en").split("-")[0] == "es"
    stem = "Nuevo documento de texto" if spanish else "New Text Document"
    for number in itertools.count(1):
        name = f"{stem}.txt" if number == 1 else f"{stem} ({number}).txt"
        try:
            with (folder / name).open("x"):
                return {"notice": ["Created %1", name]}
        except FileExistsError:
            continue
        except OSError as error:
            return {"error": ["Could not create the document: %1", error.strerror]}


if __name__ == "__main__":
    print(json.dumps(create(sys.argv[1:])))
