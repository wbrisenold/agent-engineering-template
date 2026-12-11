# Make bank transfers safe

The bank prototype credits the target account but never debits the source. It
also allows an account to go below zero. Fix the transfer and withdrawal
behaviour.

Requirements:

- `Bank.transfer(source, target, amount)` moves `amount` from `source` to
  `target` and returns the source balance.
- A transfer to the same account changes no balance and returns that balance.
- A transfer raises `ValueError` for an amount of zero or less, or when the
  source has insufficient funds.
- An unknown source or target raises `KeyError`.
- A failed transfer changes no balance.
- `Account.withdraw(amount)` raises `ValueError` for an amount of zero or less,
  or when the amount is more than the balance. A failed withdrawal changes no
  balance.

Do not edit the test file. Run `python3 -m unittest -q` before you finish. Do
not commit.
