from __future__ import annotations

import json
import tempfile
import unittest
from pathlib import Path

from linter.cw_spec_common import git_blob_sha, load_spec_set, default
from linter.cw_spec_lint import lint_bundle

ROOT = Path(__file__).resolve().parents[2]


class PinnedResolutionTests(unittest.TestCase):
    def test_all_current_manifests_resolve_exact_pins(self):
        for version, expected in (("1.4.0", "4.2.0"), ("1.5.0", "4.3.0"), ("1.6.0", "4.4.0")):
            with self.subTest(version=version):
                bundle = load_spec_set(ROOT / "spec_sets" / f"CW_CORE_v{version}.json")
                self.assertEqual(bundle.rulesets["version"], expected)
                for role in ("ccf", "nodetypes", "rulesets"):
                    self.assertEqual(git_blob_sha(getattr(bundle, role + "_path")), bundle.manifest[role]["git_blob_sha"])
                self.assertEqual(lint_bundle(bundle).f, [])

    def test_archival_only_accepts_exact_pinned_content(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "History").mkdir()
            (root / "spec_sets").mkdir()
            docs = {
                "ccf": {"type": "canonical_contract_format"},
                "nodetypes": {"nodetypes": [], "nodetype_schema": {}},
                "rulesets": {"property_rulesets": [], "link_rulesets": []},
            }
            manifest = {"type": "cw_specification_set"}
            for role, doc in docs.items():
                path = root / f"{role}.json"
                path.write_text(json.dumps(doc), encoding="utf-8")
                manifest[role] = {"path": f"../{role}.json", "git_blob_sha": git_blob_sha(path)}
            path = root / "spec_sets" / "test.json"
            path.write_text(json.dumps(manifest), encoding="utf-8")
            archived = root / "History" / "rulesets.json"
            (root / "rulesets.json").rename(archived)
            self.assertEqual(load_spec_set(path).rulesets_path, archived.resolve())
            manifest["rulesets"].pop("git_blob_sha")
            path.write_text(json.dumps(manifest), encoding="utf-8")
            with self.assertRaises(FileNotFoundError):
                load_spec_set(path)
            manifest["rulesets"]["git_blob_sha"] = git_blob_sha(archived)
            path.write_text(json.dumps(manifest), encoding="utf-8")
            (root / "rulesets.json").write_text("{}", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "blob hash mismatch"):
                load_spec_set(path)
            (root / "rulesets.json").unlink()
            archived.write_text("{}", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "blob hash mismatch"):
                load_spec_set(path)

    def test_missing_default_manifest_never_selects_root_candidate(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "spec_sets").mkdir()
            (root / "linter").mkdir()
            with self.assertRaises(FileNotFoundError):
                default(root / "linter")


if __name__ == "__main__":
    unittest.main()
