class Checkout:
    def __init__(self, store, gateway, attempts=3):
        self.store = store
        self.gateway = gateway
        self.attempts = attempts

    def pay(self, order_id):
        order = self.store.get(order_id)
        if order.paid:
            raise ValueError("order already paid")
        for _ in range(self.attempts):
            try:
                receipt = self.gateway.charge(order.total)
            except TimeoutError:
                continue
            order.paid = True
            return receipt
        raise TimeoutError("payment did not complete")
