import re
import tempfile
import unittest
from pathlib import Path

import storytool

ROOT = Path(__file__).resolve().parents[1]


class Stories(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.out = Path(tmp.name)

    def test_examples(self):
        for filename in ("README.md", "README.en.md", "AGENTS.md"):
            body = (ROOT / filename).read_text(encoding="utf-8")
            md = self.out / "example.md"
            md.write_text(re.search(r"\x60{3}markdown\n(.+?)\x60{3}", body, re.S)[1],
                          encoding="utf-8")
            ok, message = storytool.process([md], self.out)
            self.assertTrue(ok, message)

    def test_invalid_targets(self):
        for config in ("", "触发人: []", "触发人: [船夫]", "触发人: [铁蛋]\n分幕触发人:\n  未知: [铁蛋]"):
            path = self.out / "bad.md"
            path.write_text("---\n格式: 1\n故事: test\n触发: 无名岛对话后\n" + config +
                            "\n---\n# 标题\n## 幕一\n旁白\n", encoding="utf-8")
            self.assertTrue(storytool.parse(path).errors, config)

    def test_release(self):
        stories = storytool.check(sorted((ROOT / "stories").glob("*.md")))
        self.assertEqual({s.key for s in stories}, {"段氏兄妹", "孔亮", "铁蛋"})
        for story in stories:
            self.assertFalse(story.errors + story.warnings)
        acts = {a.name: a for s in stories for a in s.acts}
        self.assertEqual(len(acts), 10)
        self.assertEqual(acts["烤鱼"].speakers, [20015])
        self.assertEqual(set(acts["拾花"].speakers), {20023, 20024})
        self.assertEqual(set(acts["甜汤"].speakers), {20023, 20024})
        for key in ("拜师", "拳意", "家书", "太祖长拳"):
            self.assertEqual(acts[key].speakers, [20011])
            self.assertEqual(acts[key].team, [10701])
        for key in ("胭脂", "过山", "问路"):
            self.assertEqual(acts[key].speakers, [20006])
        folder = storytool.build(stories, self.out)
        self.assertEqual(len(list(folder.glob("*.png"))), 3)
        self.assertEqual(len(list(folder.glob("Scripts/*.lua"))), 3)
        self.assertTrue((folder / "stories.tsv").read_bytes().startswith(b"island-v2\n"))
