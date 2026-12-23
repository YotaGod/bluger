import unittest
from app import parse_csv_row


class TestParseCsvRow(unittest.TestCase):
    def test_with_role(self):
        self.assertEqual(
            parse_csv_row("Ada,ada@example.com,admin"),
            {"name": "Ada", "email": "ada@example.com", "role": "admin"},
        )

    def test_without_role(self):
        self.assertEqual(
            parse_csv_row("Grace,grace@example.com"),
            {"name": "Grace", "email": "grace@example.com", "role": "member"},
        )


if __name__ == "__main__":
    unittest.main()
