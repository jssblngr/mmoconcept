"""Offline checks. No article content or live requests."""
import json
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import patch
from urllib.error import HTTPError

import puddleopedia as p

URL = "http://puddleopedia.org/entry.php?n=Entry.Healer"
INDEX = [["timestamp", "original"], ["20230916000000", URL], ["20150101000000", URL],
         ["20230914000000", URL + "&action=edit"],
         ["20230914000000", "http://example.org/"],
         ["20230914000000", "https://www.puddleopedia.org/Entry/Other"]]
HTML = """<nav>ignore</nav><div id="wikitext"><p>Sample &amp; example</p>
<div>Second paragraph</div><script>ignore</script></div><footer>ignore</footer>"""


class ArchiveTests(unittest.TestCase):
    def test_selection(self):
        pages = p.select(INDEX)
        self.assertEqual(len(pages), 2)
        self.assertEqual(pages[0], ("Entry.Healer", "20230916000000", URL))
        with self.assertRaises(ValueError):
            p.select([])

    def test_retry_and_resume(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(p.time, "sleep"), patch.object(p, "fetch") as get:
            root = Path(tmp)
            get.side_effect = [(json.dumps(INDEX), ""), (HTML, "test-replay"),
                               HTTPError(URL, 404, "not found", {}, None)]
            self.assertTrue(p.collect(root, None))
            get.side_effect = [(HTML, "test-replay-2")]
            self.assertFalse(p.collect(root, None))
            self.assertEqual(get.call_count, 4)
            with zipfile.ZipFile(root / "Puddleopedia-reference.zip") as bundle:
                self.assertEqual(len(bundle.namelist()), 3)
                text = bundle.read(bundle.namelist()[0]).decode()
                self.assertIn(URL, text)
                self.assertIn("Sample & example\nSecond paragraph", text)
                self.assertNotIn("ignore", text)


if __name__ == "__main__":
    unittest.main()
