#!/usr/bin/env python3
"""Stream the Mailpit recovery materials without writing an unencrypted archive."""
import os
import stat
import sys
import tarfile
from pathlib import Path

paths = {
    "ca.crt": Path(os.environ["SMTP_CA_DIR"]) / "ca.crt",
    "tls.crt": Path(os.environ["MAILPIT_TLS_CERT_FILE"]),
    "tls.key": Path(os.environ["MAILPIT_TLS_KEY_FILE"]),
    "smtp-auth": Path(os.environ["MAILPIT_SMTP_AUTH_FILE"]),
    "ui-auth": Path(os.environ["MAILPIT_UI_AUTH_FILE"]),
    "smtp-password": Path(os.environ["SMTP_PASSWORD_FILE"]),
}
with tarfile.open(fileobj=sys.stdout.buffer, mode="w|") as archive:
    for name, path in paths.items():
        with path.open("rb") as source:
            info = os.fstat(source.fileno())
            if not stat.S_ISREG(info.st_mode) or info.st_size > 64 * 1024 * 1024:
                raise ValueError("Material Mailpit inválido")
            member = tarfile.TarInfo(name)
            member.size = info.st_size
            member.mode = 0o600
            archive.addfile(member, source)
