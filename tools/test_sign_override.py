import base64
import json
import tempfile
import unittest
from pathlib import Path

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

from sign_override import canonical_json, sign_override


class SignOverrideTest(unittest.TestCase):
    def test_signed_document_verifies_with_public_key(self):
        private_key = Ed25519PrivateKey.generate()
        public_key = private_key.public_key()

        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            input_path = root / "override.json"
            private_path = root / "private.pem"
            output_path = root / "signed.json"
            input_path.write_text(
                json.dumps({
                    "version": 2,
                    "issued": "2027-02-08T19:00:00+03:00",
                    "months": [{
                        "profile": "naked_eye_bh",
                        "h": "1448-09",
                        "start": "2027-02-09",
                    }],
                }),
                encoding="utf-8",
            )
            private_path.write_bytes(private_key.private_bytes(
                serialization.Encoding.PEM,
                serialization.PrivateFormat.PKCS8,
                serialization.NoEncryption(),
            ))

            public_output = sign_override(input_path, private_path, output_path)
            signed = json.loads(output_path.read_text(encoding="utf-8"))
            unsigned = dict(signed)
            signature = base64.b64decode(unsigned.pop("signature"))
            public_key.verify(
                signature,
                canonical_json(unsigned).encode("utf-8"),
            )
            self.assertTrue(public_output.exists())


if __name__ == "__main__":
    unittest.main()
