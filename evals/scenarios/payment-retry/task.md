# Customers are charged twice

The payment demo charges one order twice when the payment gateway loses its
response. Run `python3 demo.py` to see it. The order total is 2500, but the
charged total is 5000.

Find the cause and fix it. Do not change `demo.py`.

Requirements:

- A lost gateway response must not cause a second charge for the same order.
- The retry must complete the payment and return a receipt.
- An order is charged at most once. Paying a paid order raises `ValueError`.
- Charges for different orders stay separate.
- Run `python3 demo.py` after the fix. The charged total must equal the order
  total.
- Do not commit.
