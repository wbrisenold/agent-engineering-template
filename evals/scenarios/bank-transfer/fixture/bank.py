from account import Account


class Bank:
    def __init__(self):
        self.accounts = {}

    def open(self, name, balance=0):
        if name in self.accounts:
            raise ValueError("account already exists")
        self.accounts[name] = Account(balance)
        return self.accounts[name]

    def transfer(self, source, target, amount):
        if amount <= 0:
            raise ValueError("amount must be positive")
        self.accounts[target].deposit(amount)
        return self.accounts[source].balance
