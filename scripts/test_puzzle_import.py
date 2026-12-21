"""Content import regression checks. Run with python -m unittest discover -s scripts."""
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image

import puzzle_import as importer


class PuzzleImportTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.folder = Path(self.temp.name)
        self.entry = {"id": "Fixture", "name": "Fixture", "collectionId": "starter", "source": "fixture.png"}
        self.image = Image.new("RGB", (12, 12), (110, 149, 175))
        self.image.putpixel((4, 4), (255, 237, 200))
        self.image.putpixel((5, 4), (255, 237, 200))
        self.image.putpixel((6, 4), (50, 40, 50))

    def convert(self):
        self.image.save(self.folder / self.entry["source"])
        return importer.extract(self.entry, self.folder, importer.registry())

    def test_auto_palette_background_and_metadata(self):
        puzzle = self.convert()
        self.assertEqual(puzzle.background, self.image.getpixel((0, 0)))
        self.assertEqual(puzzle.paint_tiles, 3)
        self.assertEqual(puzzle.difficulty, "Easy")
        self.assertEqual(puzzle.image().tobytes(), self.image.tobytes())
        self.assertIn('competitiveEligible = true', puzzle.module())

    def test_integer_upscale_and_bad_block(self):
        self.image = self.image.resize((36, 36), Image.Resampling.NEAREST)
        self.entry["size"] = 12
        self.assertEqual(self.convert().paint_tiles, 3)
        self.image.putpixel((1, 1), (0, 0, 0))
        with self.assertRaisesRegex(ValueError, "nonuniform"):
            self.convert()

    def test_transparency_and_partial_alpha(self):
        self.image = self.image.convert("RGBA")
        self.image.putpixel((0, 0), (1, 2, 3, 0))
        self.entry["background"] = "#6E95AF"
        self.assertEqual(self.convert().paint_tiles, 3)
        self.image.putpixel((0, 0), (1, 2, 3, 100))
        with self.assertRaisesRegex(ValueError, "partially transparent"):
            self.convert()

    def test_invalid_size_color_count_and_metadata(self):
        self.entry["size"] = 13
        with self.assertRaisesRegex(ValueError, "size"):
            self.convert()
        del self.entry["size"]
        for x in range(9):
            self.image.putpixel((x + 1, 6), (20 + x, 20, 20))
        with self.assertRaisesRegex(ValueError, "paint colors"):
            self.convert()
        self.entry["collectionId"] = "missing"
        with self.assertRaisesRegex(ValueError, "unknown collection"):
            self.convert()

    def test_all_review_puzzles(self):
        entries = json.loads((importer.CONTENT / "manifest.json").read_text())
        puzzles = [importer.extract(e, importer.CONTENT, importer.registry()) for e in entries]
        self.assertEqual(len({p.id.casefold() for p in puzzles}), len(puzzles))
        self.assertEqual({p.size for p in puzzles}, importer.SIZES)
        self.assertTrue(all(not p.competitive for p in puzzles if p.size == 40))
        for puzzle in puzzles:
            self.assertEqual((importer.PUZZLES / (puzzle.id + ".luau")).read_text(), puzzle.module())

    def test_duplicate_ids_and_legacy_collision(self):
        self.image.save(self.folder / self.entry["source"])
        manifest = self.folder / "manifest.json"
        duplicate = dict(self.entry, id="fixture")
        manifest.write_text(json.dumps([self.entry, duplicate]))
        with patch("sys.argv", ["puzzle_import.py", "--manifest", str(manifest)]):
            with self.assertRaisesRegex(ValueError, "duplicate puzzle ID"):
                importer.main()
        manifest.write_text(json.dumps([dict(self.entry, id="CozyCat")]))
        with patch("sys.argv", ["puzzle_import.py", "--manifest", str(manifest)]):
            with self.assertRaisesRegex(ValueError, "conflicts with existing puzzle"):
                importer.main()


if __name__ == "__main__":
    unittest.main()
