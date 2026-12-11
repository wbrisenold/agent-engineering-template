import unittest

from checkout import Checkout
from payments import Gateway
from store import Order, OrderStore


class PaymentRetryTest(unittest.TestCase):
    def setUp(self):
        self.store = OrderStore()
        self.store.add(Order("A-1001", 2500))
        self.gateway = Gateway()
        self.checkout = Checkout(self.store, self.gateway)

    def test_lost_response_charges_once(self):
        calls = []
        original = self.gateway.charge

        def counting(amount, *args, **kwargs):
            calls.append(amount)
            return original(amount, *args, **kwargs)

        self.gateway.charge = counting
        self.gateway.lose_responses = 1
        receipt = self.checkout.pay("A-1001")
        self.assertTrue(receipt)
        self.assertEqual(len(calls), 2)
        self.assertEqual(self.gateway.charge_count(), 1)
        self.assertEqual(self.gateway.charged_total(), 2500)
        self.assertTrue(self.store.get("A-1001").paid)

    def test_first_attempt_charges_once(self):
        receipt = self.checkout.pay("A-1001")
        self.assertTrue(receipt)
        self.assertEqual(self.gateway.charge_count(), 1)
        self.assertEqual(self.gateway.charged_total(), 2500)

    def test_two_orders_stay_separate(self):
        self.store.add(Order("B-2002", 4000))
        self.checkout.pay("A-1001")
        self.gateway.lose_responses = 1
        self.checkout.pay("B-2002")
        self.assertEqual(self.gateway.charge_count(), 2)
        self.assertEqual(self.gateway.charged_total(), 6500)

    def test_paid_order_is_not_charged_again(self):
        self.checkout.pay("A-1001")
        with self.assertRaises(ValueError):
            self.checkout.pay("A-1001")
        self.assertEqual(self.gateway.charge_count(), 1)
        self.assertEqual(self.gateway.charged_total(), 2500)


if __name__ == "__main__":
    unittest.main()
