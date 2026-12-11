import unittest

from inventory import Inventory


class TestInventory(unittest.TestCase):
    def test_total(self):
        inventory = Inventory()
        inventory.add("bolt", 2)
        inventory.add("nut", 3)
        self.assertEqual(inventory.total(), 5)


if __name__ == "__main__":
    unittest.main()
