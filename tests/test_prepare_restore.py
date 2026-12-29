import gzip
import importlib.util
from pathlib import Path
import tempfile
import unittest


script = Path(__file__).resolve().parents[1] / "scripts" / "prepare-restore.py"
spec = importlib.util.spec_from_file_location("prepare_restore", script)
restore = importlib.util.module_from_spec(spec)
spec.loader.exec_module(restore)


class ExtractDumpTest(unittest.TestCase):
    def test_selects_application_sections_and_excludes_mysql(self):
        source_data = (
            b"header\n-- Current Database: `mysql`\nsecret system tables\n"
            b"-- Current Database: `wp`\nwp tables\n"
            b"-- Current Database: `mysql`\nsecret routines\n"
            b"-- Current Database: `wp`\nwp routines\n"
            b"-- Dump completed on today\n"
        )
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "in.gz"
            target = Path(directory) / "out.gz"
            with gzip.open(source, "wb") as file:
                file.write(source_data)
            restore.extract_dump(source, target, {"wp"})
            with gzip.open(target, "rb") as file:
                data = file.read()
            self.assertIn(b"wp tables\n", data)
            self.assertIn(b"wp routines\n", data)
            self.assertNotIn(b"secret", data)
            self.assertIn(b"-- Dump completed on today\n", data)

    def test_rejects_missing_database(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "in.gz"
            with gzip.open(source, "wb") as file:
                file.write(b"-- Current Database: `mysql`\n")
            with self.assertRaises(ValueError):
                restore.extract_dump(source, Path(directory) / "out.gz", {"wp"})

    def test_rejects_incomplete_dump(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "in.gz"
            with gzip.open(source, "wb") as file:
                file.write(b"-- Current Database: `wp`\n")
            with self.assertRaisesRegex(ValueError, "completion marker"):
                restore.extract_dump(source, Path(directory) / "out.gz", {"wp"})


if __name__ == "__main__":
    unittest.main()
