class Order:
    def __init__(self, order_id, total):
        self.order_id = order_id
        self.total = total
        self.paid = False


class OrderStore:
    def __init__(self):
        self.orders = {}

    def add(self, order):
        if order.order_id in self.orders:
            raise ValueError("duplicate order id")
        self.orders[order.order_id] = order
        return order

    def get(self, order_id):
        return self.orders[order_id]
