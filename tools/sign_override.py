import argparse
import base64
import json
from pathlib import Path

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import (
    Ed25519PrivateKey,
)
from cryptography.hazmat.primitives.serialization import Encoding


def canonical_json(value):
    return json.dumps(
        value,
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
    )


def sign_override(input_path: Path, private_key_path: Path, output_path: Path):
    document = json.loads(input_path.read_text(encoding="utf-8"))
    if not isinstance(document, dict):
        raise ValueError("Override JSON must be an object")
    unsigned = dict(document)
    unsigned.pop("signature", None)

    private_key_pem = private_key_path.read_bytes()
    private_key = serialization.load_pem_private_key(
        private_key_pem,
        password=None,
    )
    if not isinstance(private_key, Ed25519PrivateKey):
        raise ValueError("Private key must be Ed25519")

    signature = private_key.sign(canonical_json(unsigned).encode("utf-8"))
    document["signature"] = base64.b64encode(signature).decode("ascii")
    output_path.write_text(
        json.dumps(document, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )

    public_key = private_key.public_key()
    public_pem = public_key.public_bytes(
        Encoding.PEM,
        serialization.PublicFormat.SubjectPublicKeyInfo,
    )
    public_output = output_path.with_suffix(".public_key.pem")
    public_output.write_bytes(public_pem)
    return public_output


def main():
    parser = argparse.ArgumentParser(
        description="Sign a Shia Calendar month override JSON document",
    )
    parser.add_argument("input", type=Path)
    parser.add_argument("private_key", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    public_output = sign_override(args.input, args.private_key, args.output)
    print(f"Signed override: {args.output}")
    print(f"Public key: {public_output}")


if __name__ == "__main__":
    main()
