"""Focused tests for measuring source alpha bounds without resizing artwork."""

import importlib.util
from pathlib import Path
from io import BytesIO
import tempfile
import sys
import unittest
from unittest.mock import patch

from PIL import Image


source = Path(__file__).resolve().parent.parent / "DevDocs" / "GenerateIconTextureBounds.py"
spec = importlib.util.spec_from_file_location("icon_bounds_generator", source)
assert spec is not None and spec.loader is not None
generator = importlib.util.module_from_spec(spec)
spec.loader.exec_module(generator)


class IconTextureBoundsGeneratorTests(unittest.TestCase):
    def test_transparent_padding_and_non_square_dimensions(self):
        image = Image.new("RGBA", (128, 64))
        image.paste((255, 255, 255, 255), (32, 8, 96, 56))
        image.putpixel((31, 7), (255, 255, 255, 1))
        source = BytesIO()
        image.save(source, format="DDS")
        source.seek(0)
        self.assertEqual(generator.measure_bounds(source), (15.5, 7, 48, 56))

    def test_fully_transparent_and_non_dds_sources_are_rejected(self):
        image = Image.new("RGBA", (32, 32))
        transparent = BytesIO()
        image.save(transparent, format="DDS")
        transparent.seek(0)
        with self.assertRaisesRegex(ValueError, "no visible pixels"):
            generator.measure_bounds(transparent)
        wrong_format = BytesIO()
        image.save(wrong_format, format="PNG")
        wrong_format.seek(0)
        with self.assertRaisesRegex(ValueError, "Expected an ESO DDS"):
            generator.measure_bounds(wrong_format)

    def test_missing_required_sources_fail_without_a_partial_output(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "LibTimsUtilities.txt").write_text("", encoding="utf-8")
            (root / "IconPickerCatalog.lua").write_text("", encoding="utf-8")
            output = root / "bounds.lua"
            with self.assertRaisesRegex(FileNotFoundError, "Missing required DDS textures"):
                generator.generate(root, output, root)
            self.assertFalse(output.exists())

    def test_default_output_is_library_owned(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "LibTimsUtilities.txt").write_text("", encoding="utf-8")
            (root / "IconPickerCatalog.lua").write_text("", encoding="utf-8")
            art = root / "textures" / "esoui" / "art"
            art.mkdir(parents=True)
            Image.new("RGBA", (2, 2), (255, 255, 255, 255)).save(art / "icon.dds", format="DDS")
            arguments = ["generator", "--addon-root", str(root), "--textures-directory", str(root / "textures")]
            with patch.object(sys, "argv", arguments), patch.object(generator, "required_paths", return_value=set()):
                generator.main()
            generated = (root / "IconTextureBounds.lua").read_text(encoding="ascii")
            self.assertIn("LibTimsUtilities.IconTextureBounds = {", generated)
            self.assertIn('["icon.dds"]', generated)


if __name__ == "__main__":
    unittest.main()
