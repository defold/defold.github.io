import re
import unittest
from pathlib import Path

from llms import resolve_manual_links


class ManualLinkTests(unittest.TestCase):
    def test_only_generated_manuals_get_markdown_links(self):
        text = "[A](#manuals:one) [B](#manuals:two) [C](#manuals:old) [D](#manuals:one#setup)"
        available = {"/manuals/one"}
        redirects = {"/manuals/old": "/extension-demo/"}
        fallback = ("[B](https://defold.com/manuals/two/) [C](https://defold.com/extension-demo/) "
                    "[D](https://defold.com/manuals/one/#setup)")
        self.assertEqual("[A](https://defold.com/llms/manuals/one.md) " + fallback,
                         resolve_manual_links(text, available, redirects))
        self.assertEqual("[A](#manuals:one) " + fallback,
                         resolve_manual_links(text, available, redirects, aggregate=True))

    def test_generated_links_and_aggregate_anchors_exist(self):
        root = Path(__file__).resolve().parents[1]
        for source in (root / "llms").rglob("*.md"):
            for path in re.findall(r"\\]\\(https://defold.com/(llms/[^)]+)\\)", source.read_text()):
                self.assertTrue(path.endswith(".md") and "#" not in path and (root / path).is_file(),
                                (source, path))
        for filename in ("llms-manuals.txt", "llms-full.txt"):
            text = (root / filename).read_text()
            anchors = set(re.findall(r"\\{#(manuals:[^}]+)\\}", text))
            links = set(re.findall(r"\\]\\(#(manuals:[^)]+)\\)", text))
            self.assertFalse(links - anchors, (filename, links - anchors))
