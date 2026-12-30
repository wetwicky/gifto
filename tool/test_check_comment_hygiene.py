#!/usr/bin/env python3
"""Unit tests for tool/check-comment-hygiene."""

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
SCRIPT = REPO_ROOT / "tool" / "check-comment-hygiene"


def run_guard(root: Path) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, str(SCRIPT), "--root", str(root)],
        capture_output=True,
        text=True,
        check=False,
    )


def init_git_repo(root: Path, files: dict[str, str]) -> None:
    subprocess.run(["git", "init", "-q"], cwd=root, check=True)
    for rel, content in files.items():
        path = root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")
    subprocess.run(["git", "add", "."], cwd=root, check=True)


class CommentHygieneGuardTest(unittest.TestCase):
    def test_clean_repo_passes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            init_git_repo(
                root,
                {
                    "apps/gifto/lib/sample.dart": "// Plain English technical comment.\nconst label = 'US-GFT-99 inside a string literal';\n",
                    "services/api/Sample.cs": "/// <summary>Domain invariant.</summary>\npublic class Sample {}\n",
                    "apps/gifto/lib/core/l10n/app_en.arb": '{"@@locale": "en", "title": "Title", "@title": {"description": "Screen title."}}\n',
                    "apps/gifto/l10n.yaml": "# Localization config\narb-dir: lib/core/l10n\n",
                },
            )
            res = run_guard(root)
            self.assertEqual(res.returncode, 0, msg=res.stdout + res.stderr)

    def test_flags_story_id_in_dart_line_and_block_comments(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            init_git_repo(
                root,
                {
                    "apps/gifto/lib/a.dart": "// Implements US-GFT-14 behavior.\nvoid a() {}\n",
                    "apps/gifto/lib/b.dart": "/* See US-APP-33 for details */\nvoid b() {}\n",
                },
            )
            res = run_guard(root)
            self.assertNotEqual(res.returncode, 0)
            self.assertIn("apps/gifto/lib/a.dart:1", res.stdout + res.stderr)
            self.assertIn("apps/gifto/lib/b.dart:1", res.stdout + res.stderr)

    def test_flags_pr_issue_and_bot_names_in_cs_comments(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            init_git_repo(
                root,
                {
                    "services/api/A.cs": "/// Review of PR #48\npublic class A {}\n",
                    "services/api/B.cs": "// Fixes issue #54\npublic class B {}\n",
                    "services/api/C.cs": "// Designed by Archie and Équerre\npublic class C {}\n",
                },
            )
            res = run_guard(root)
            self.assertNotEqual(res.returncode, 0)
            out = res.stdout + res.stderr
            self.assertIn("services/api/A.cs:1", out)
            self.assertIn("services/api/B.cs:1", out)
            self.assertIn("services/api/C.cs:1", out)

    def test_flags_arb_descriptions_but_not_message_values(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            init_git_repo(
                root,
                {
                    "apps/gifto/lib/core/l10n/app_en.arb": (
                        '{\n'
                        '  "@@locale": "en",\n'
                        '  "good": "Archie is a name in user text",\n'
                        '  "@good": {"description": "Clean description."},\n'
                        '  "bad": "Hello",\n'
                        '  "@bad": {"description": "Added for US-GFT-46 (flag F3)."}\n'
                        '}\n'
                    ),
                },
            )
            res = run_guard(root)
            self.assertNotEqual(res.returncode, 0)
            out = res.stdout + res.stderr
            self.assertIn("app_en.arb", out)
            self.assertIn("@bad", out)
            self.assertNotIn("@good", out)

    def test_flags_yaml_comments_only(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            init_git_repo(
                root,
                {
                    "config.yaml": 'url: "https://example.com/#issue #1"\n# From PR #12\n',
                },
            )
            res = run_guard(root)
            self.assertNotEqual(res.returncode, 0)
            out = res.stdout + res.stderr
            self.assertIn("config.yaml:2", out)
            self.assertNotIn("config.yaml:1", out)

    def test_excludes_docs_readme_and_generated_clients(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            init_git_repo(
                root,
                {
                    "docs/note.yaml": "# US-GFT-46\n",
                    "clients/dart/lib/gen.dart": "// US-GFT-46\n",
                    "README.md": "US-GFT-46\n",
                },
            )
            res = run_guard(root)
            self.assertEqual(res.returncode, 0, msg=res.stdout + res.stderr)


if __name__ == "__main__":
    unittest.main()
