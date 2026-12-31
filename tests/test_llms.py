import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path
from urllib.parse import urlsplit

from llms import generate_llms_manuals


class ManualExportTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.addCleanup(os.chdir, Path.cwd())
        os.chdir(tmp.name)
        Path("_data").mkdir()
        Path("_data/manual_redirects.json").write_text('{"/manuals/old": "/extension-demo/"}')
        Path("_data/manual_fragments.yml").write_text('"/manuals/start/#old":\n  path: /manuals/unlisted\n')
        Path("_data/refindex.json").write_text("[]")
        self.index = {"navigation": {"manuals": [{"name": "Basics", "items": [
            {"name": "Start", "path": "/manuals/start/"},
            {"name": "Details", "path": "/manuals/start/#details"},
        ]}]}}
        self.guide("manuals/start.md", "# Start\n\n## Details\n\n[Next](/manuals/unlisted/?a=1#setup)\n"
                   "[Moved](/manuals/old/)\n[Section](/manuals/start/#old)")
        Path("_includes/shared/en").mkdir(parents=True)
        Path("_includes/shared/en/start.md").write_text("{{ include.intro }}")
        self.guide("manuals/unlisted.md", "{% include shared/en/start.md intro='Preamble' %}\n\n```sh\n# Comment\n[Code](/manuals/start/)\n```\n\n"
                   "## Setup\n\n---\n\nKeep this text.\n\n---\n\n`[Inline](/manuals/start/)`")
        self.guide("manuals/old.md", "Moved to [Demo](/extension-demo/).")
        self.guide("extension-demo/index.md", "# Demo\n\n[Chapter](chapter)")
        self.guide("extension-demo/chapter.md", "# Chapter")
        self.guide("extension-demo/zh/index.md", "# Translation", locale="zh")
        self.guide("_llms/manuals/stale.md", "# Stale")

    def guide(self, path, text, locale="en"):
        source = Path(path)
        source.parent.mkdir(parents=True, exist_ok=True)
        source.write_text(f"---\nlayout: manual\nlocale: {locale}\n---\n\n{text}\n")

    def test_navigation_only_controls_order_and_labels(self):
        generate_llms_manuals(self.index)
        out = Path("llms/manuals")
        self.assertEqual({"start.md", "unlisted.md", "extension-demo.md", "extension-demo/chapter.md"},
                         {str(p.relative_to(out)) for p in out.rglob("*.md")})
        start = (out / "start.md").read_text()
        self.assertIn("[Next](https://defold.com/llms/manuals/unlisted.md?a=1#setup)", start)
        self.assertIn("[Moved](https://defold.com/llms/manuals/extension-demo.md)", start)
        self.assertIn("[Section](https://defold.com/llms/manuals/unlisted.md)", start)
        self.assertIn("extension-demo/chapter.md)", (out / "extension-demo.md").read_text())
        self.assertIn("start.md#details)", Path("llms/manuals.md").read_text())
        for name in ("llms-manuals.txt", "llms-full.txt"):
            text = Path(name).read_text()
            self.assertEqual(1, text.count("{#manuals:start}"))
            self.assertIn("## Setup {#manuals:unlisted}", text)
            self.assertIn("Preamble\n\n```sh", text)
            self.assertIn("---\n\nKeep this text.\n\n---", text)
            self.assertIn("[Code](/manuals/start/)", text)
            self.assertIn("`[Inline](/manuals/start/)`", text)
            self.assertIn("[Moved](#manuals:extension-demo)", text)

    def test_rebuild_uses_current_sources_and_removes_deleted_chapters(self):
        generate_llms_manuals(self.index)
        self.guide("manuals/old.md", "# Restored")
        # Extension updates run independently from the manual importer.
        Path("_data/learnindex.json").write_text(json.dumps(self.index))
        with zipfile.ZipFile("extension-demo.zip", "w") as archive:
            archive.writestr("extension-demo-master/docs/index.md", "# Updated")
        update = Path(__file__).resolve().parents[1] / "update.py"
        subprocess.run([sys.executable, update, "--extension", "extension-demo", "extensions"], check=True)
        self.assertFalse(Path("llms/manuals/extension-demo/chapter.md").exists())
        self.assertIn("/manuals/old.md)", Path("llms/manuals/start.md").read_text())
        self.assertIn("# Updated {#manuals:extension-demo}", Path("llms-full.txt").read_text())


class PublishedLinkTests(unittest.TestCase):
    def test_generated_links_and_aggregate_anchors_exist(self):
        root = Path(__file__).resolve().parents[1]
        manuals = root / "llms" / "manuals"
        expected = {"manuals:" + ":".join(p.relative_to(manuals).with_suffix("").parts)
                    for p in manuals.rglob("*.md")}
        self.assertTrue(expected)
        sources = list((root / "llms").rglob("*.md"))
        for filename in ("llms-manuals.txt", "llms-full.txt"):
            sources.append(root / filename)
            text = (root / filename).read_text()
            anchors = re.findall(r"\{#(manuals:[^}]+)\}", text)
            links = set(re.findall(r"\]\(#(manuals:[^)]+)\)", text))
            self.assertCountEqual(expected, anchors, filename)
            self.assertEqual(expected, links, filename)

        targets = set()
        for source in sources:
            for url in re.findall(r"\]\((https://defold\.com/llms/[^)\s]+)\)", source.read_text()):
                parsed = urlsplit(url)
                self.assertTrue(parsed.path.endswith(".md") and not parsed.fragment.endswith(".md"), (source, url))
                self.assertTrue((root / parsed.path.lstrip("/")).is_file(), (source, url))
                targets.add(parsed.path)
        self.assertTrue(targets)
