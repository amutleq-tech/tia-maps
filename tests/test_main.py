import hashlib
import json
import unittest
from unittest.mock import patch

import main


class NearbySitesTests(unittest.TestCase):
    def test_default_is_empty_when_postgis_is_not_configured(self):
        with patch.object(main, "engine", None), patch.object(
            main, "DEMO_ENABLED", True
        ):
            self.assertEqual(main.nearby_sites(32.25, 37.25, 5000, "public"), [])

    def test_demo_requires_explicit_demo_role_and_is_hashed(self):
        with patch.object(main, "engine", None), patch.object(
            main, "DEMO_ENABLED", True
        ):
            self.assertEqual(main.nearby_sites(32.25, 37.25, 5000, "public"), [])
            site = main.nearby_sites(32.25, 37.25, 5000, "demo")[0]

        self.assertTrue(site.is_mock)
        self.assertEqual(site.source_type, "MOCK_DEMO")
        self.assertRegex(site.raw_sha256, r"^[a-f0-9]{64}$")
        record = site.model_dump(exclude={"record_sha256"})
        canonical = json.dumps(
            record, sort_keys=True, ensure_ascii=False, separators=(",", ":")
        )
        self.assertEqual(
            site.record_sha256, hashlib.sha256(canonical.encode("utf-8")).hexdigest()
        )

    def test_transparency_endpoint_discloses_demo_mode(self):
        with patch.object(main, "DEMO_ENABLED", False):
            self.assertFalse(main.transparency()["demo_enabled"])


if __name__ == "__main__":
    unittest.main()
