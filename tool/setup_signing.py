"""Configure Vinandi signing from the maintainer's computer and publish main."""
import base64
import getpass
import os
from pathlib import Path
import subprocess
import sys

REPO = "Rakesh-Manthri/Vinandi"


def gh(*args, data=None):
    return subprocess.run(
        ["gh", *args, "--repo", REPO], input=data, check=True
    )


def main():
    os.umask(0o077)
    gh("secret", "list")
    print("Use the original release key for all updates.")
    source = input("Keystore path, or type NEW for the first release only: ").strip()
    create = source == "NEW"
    path = (Path.home() / ".vinandi" / "release.p12" if create
            else Path(source).expanduser().resolve())
    if create:
        if path.exists():
            sys.exit(f"Already exists. Use the existing path instead: {path}")
        path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    elif not path.is_file():
        sys.exit("Keystore not found.")
    alias = "vinandi" if create else input("Signing alias: ").strip()
    password = getpass.getpass("Keystore password: ")
    if not alias or not password:
        sys.exit("Alias and password are required.")
    if create:
        if len(password) < 12 or password != getpass.getpass("Confirm password: "):
            sys.exit("Use a matching password of at least 12 characters.")
        key_password = password
    else:
        key_password = getpass.getpass("Key password (Enter if same): ") or password

    def keytool(*args):
        subprocess.run(
            ["keytool", *args, "-keystore", str(path), "-alias", alias,
             "-storepass:env", "STORE_PASS", "-keypass:env", "KEY_PASS"],
            check=True, stdout=subprocess.DEVNULL, stdin=subprocess.DEVNULL,
            env={**os.environ, "STORE_PASS": password, "KEY_PASS": key_password},
        )

    if create:
        keytool("-genkeypair", "-storetype", "PKCS12", "-keyalg", "RSA",
                "-keysize", "3072", "-validity", "10000", "-dname", "CN=Vinandi")
        print(f"Back up {path} and its password securely before publishing.")
    # Signing a disposable CSR proves that the private key can be opened.
    keytool("-certreq")
    encoded = base64.b64encode(path.read_bytes())
    if len(encoded) > 48 * 1024:
        sys.exit("Keystore exceeds the GitHub Actions secret size limit.")
    if input(f"Set or replace four signing secrets on {REPO} and publish main? [y/N] ").lower() != "y":
        return
    for name, value in {
        "STORE_PASSWORD": password.encode(),
        "KEY_PASSWORD": key_password.encode(),
        "KEY_ALIAS": alias.encode(),
        "KEYSTORE_BASE64": encoded,
    }.items():
        gh("secret", "set", "VINANDI_" + name, data=value)
    gh("workflow", "run", "android.yml", "--ref", "main", "-f", "publish=true")


if __name__ == "__main__":
    main()
