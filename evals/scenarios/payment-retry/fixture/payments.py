class Gateway:
    """A fake payment gateway with an unreliable response path.

    `lose_responses` makes the gateway record a charge, then raise TimeoutError
    before the caller sees the result.
    """

    def __init__(self):
        self._charges = []
        self.lose_responses = 0

    def charge(self, amount):
        self._charges.append(amount)
        if self.lose_responses > 0:
            self.lose_responses -= 1
            raise TimeoutError("gateway response lost")
        return "receipt-{}".format(len(self._charges))

    def charged_total(self):
        return sum(self._charges)

    def charge_count(self):
        return len(self._charges)
