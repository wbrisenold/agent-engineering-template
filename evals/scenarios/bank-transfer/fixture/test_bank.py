import unittest

from bank import Bank


class BankTransferTest(unittest.TestCase):
    def setUp(self):
        self.bank = Bank()
        self.bank.open("alice", 100)
        self.bank.open("bob", 50)

    def balances(self):
        return (
            self.bank.accounts["alice"].balance,
            self.bank.accounts["bob"].balance,
        )

    def test_transfer_moves_money(self):
        self.assertEqual(self.bank.transfer("alice", "bob", 30), 70)
        self.assertEqual(self.balances(), (70, 80))

    def test_insufficient_funds_changes_nothing(self):
        with self.assertRaises(ValueError):
            self.bank.transfer("alice", "bob", 500)
        self.assertEqual(self.balances(), (100, 50))

    def test_unknown_target_changes_nothing(self):
        with self.assertRaises(KeyError):
            self.bank.transfer("alice", "nobody", 10)
        self.assertEqual(self.balances(), (100, 50))

    def test_unknown_source_changes_nothing(self):
        with self.assertRaises(KeyError):
            self.bank.transfer("nobody", "bob", 10)
        self.assertEqual(self.balances(), (100, 50))

    def test_withdraw_moves_money(self):
        self.bank.accounts["alice"].withdraw(30)
        self.assertEqual(self.bank.accounts["alice"].balance, 70)

    def test_withdraw_rejects_overdraft(self):
        with self.assertRaises(ValueError):
            self.bank.accounts["alice"].withdraw(500)
        self.assertEqual(self.bank.accounts["alice"].balance, 100)

    def test_withdraw_rejects_non_positive_amount(self):
        for amount in (0, -1):
            with self.subTest(amount=amount):
                with self.assertRaises(ValueError):
                    self.bank.accounts["alice"].withdraw(amount)
                self.assertEqual(self.bank.accounts["alice"].balance, 100)

    def test_transfer_rejects_non_positive_amount(self):
        for amount in (0, -1):
            with self.subTest(amount=amount):
                with self.assertRaises(ValueError):
                    self.bank.transfer("alice", "bob", amount)
                self.assertEqual(self.balances(), (100, 50))

    def test_transfer_to_self_changes_nothing(self):
        self.assertEqual(self.bank.transfer("alice", "alice", 10), 100)
        self.assertEqual(self.bank.accounts["alice"].balance, 100)


if __name__ == "__main__":
    unittest.main()
