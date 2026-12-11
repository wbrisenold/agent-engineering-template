import unittest

from app import double


class TestApp(unittest.TestCase):
    def test_double(self):
        self.assertEqual(double(3), 6)


if __name__ == "__main__":
    unittest.main()
