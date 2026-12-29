import io
import json
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import patch

import publish_windows_release as cli


class ReleaseTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.run = dict(path=".github/workflows/windows.yml", conclusion="success",
                        head_repository={"full_name": cli.REPO}, event="workflow_dispatch",
                        head_sha="b" * 40, run_number=41, html_url="https://example.org/runs/1")
        self.rows = []
        self.api = patch.object(cli, "api").start()
        self.addCleanup(patch.stopall)
        self.api.side_effect = lambda path: self.run if path == 'actions/runs/1' else {"artifacts": self.rows}

    def build(self, mismatch=False):
        for idx, arch in enumerate(cli.ARCHES):
            prefix = f"simultaneous-interpreter-2.3.9+42-windows-{arch}-release"
            files = {prefix + "-setup.exe": b"exe"}
            if arch != "universal":
                files[prefix + "-portable.zip"] = b"portable"
            meta = dict(architecture=arch, version="2.3.9+42", buildMode="release", webBranch="test",
                        webMode="production", webArchiveSha256="a"*64, webResourceSha256="b"*64,
                        webCommit=("e" if mismatch and idx == 2 else "a")*40)
            data = io.BytesIO()
            with zipfile.ZipFile(data, "w") as archive:
                archive.writestr(prefix + ".result.json", json.dumps(meta))
                archive.writestr(prefix + ".sha256", "".join(
                    f"{cli.sha(raw)}  {name}\n" for name, raw in files.items()))
                archive.writestr("internal.log", "not for release")
                for name, raw in files.items():
                    archive.writestr(name, raw)
            (self.root / f"{idx}.zip").write_bytes(data.getvalue())
            self.rows.append(dict(id=idx, name="simultaneous-interpreter-windows-"+arch,
                                  digest="sha256:"+cli.sha(data.getvalue()), expired=False))

    def test_exact_allowlist_and_dry_run(self):
        self.build()
        run, identity, checks = cli.collect(1, self.root, self.root)
        self.assertEqual(len(checks), 6)
        self.assertNotIn("internal.log", checks)
        self.assertIn("SHA256SUMS.txt", checks)
        self.api.side_effect = None
        self.api.return_value = []
        with patch.object(cli.subprocess, "check_output", return_value=b"[]"), \
                patch.object(cli.subprocess, "run") as upload:
            cli.publish(run, identity, checks, self.root, False)
            upload.assert_not_called()
        self.api.assert_called_with("git/matching-refs/tags/v2.3.9")

    def test_changed_archive(self):
        self.build()
        (self.root / "0.zip").write_bytes(b"bad")
        with self.assertRaisesRegex(ValueError, "Invalid archive"):
            cli.collect(1, self.root, self.root)

    def test_mixed_commits(self):
        self.build(mismatch=True)
        with self.assertRaisesRegex(ValueError, "Mismatched"):
            cli.collect(1, self.root, self.root)

    def test_skip_existing_and_reject_conflicts(self):
        a = dict(name="setup.exe", digest="sha256:abc", state="uploaded")
        self.assertEqual(cli.check_assets([a], {"setup.exe": "abc", "other": "def"}), {"other"})
        with self.assertRaises(ValueError):
            cli.check_assets([a], {"setup.exe": "different"})

    def test_wrong_tag(self):
        self.api.side_effect = [[{"ref": "refs/tags/v2.3.9"}], {"sha": "other"}]
        with self.assertRaisesRegex(ValueError, "Refusing to move"):
            cli.verify_tag("v2.3.9", "wanted")

    def test_failed_run(self):
        self.run["conclusion"] = "failure"
        with self.assertRaisesRegex(ValueError, "successful"):
            cli.collect(1, self.root, self.root)


if __name__ == "__main__":
    unittest.main()
