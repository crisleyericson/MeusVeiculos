#!/usr/bin/env python3
"""Extract only the expected Staging key and certificate files into a new directory."""
import os
import re
import sys
import tarfile
from pathlib import Path

target = Path(sys.argv[1])
target.mkdir(mode=0o700)
mailpit = len(sys.argv) == 3 and sys.argv[2] == "mailpit"
required = ({"ca.crt", "tls.crt", "tls.key", "smtp-auth", "ui-auth", "smtp-password"} if mailpit else
            {"certs/sign.pfx", "certs/encrypt.pfx", "run/secrets/signing_password", "run/secrets/encryption_password"})
found = set()
keys = 0
with tarfile.open(fileobj=sys.stdin.buffer, mode="r|*") as archive:
    for member in archive:
        name = member.name.rstrip("/")
        if member.isdir() and name in {"keys", "certs", "run", "run/secrets"}:
            continue
        is_key = not mailpit and bool(re.fullmatch(r"keys/key-[0-9a-fA-F-]+\.xml", name))
        if not member.isfile() or not (is_key or name in required) or name in found or member.size > 64 * 1024 * 1024:
            raise ValueError("Arquivo inesperado no backup")
        found.add(name)
        keys += int(is_key)
        path = target / name
        path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
        with archive.extractfile(member) as source, open(path, "xb") as destination:
            os.chmod(path, 0o600)
            while chunk := source.read(1024 * 1024):
                destination.write(chunk)
if not required.issubset(found) or (not mailpit and not keys):
    raise ValueError("Backup não contém todos os materiais obrigatórios")
