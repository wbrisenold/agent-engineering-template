from checkout import Checkout
from payments import Gateway
from store import Order, OrderStore


def main():
    store = OrderStore()
    store.add(Order("A-1001", 2500))
    gateway = Gateway()
    gateway.lose_responses = 1
    checkout = Checkout(store, gateway)
    try:
        receipt = checkout.pay("A-1001")
    except TimeoutError as error:
        print("payment failed:", error)
    else:
        print("paid:", receipt)
    print("order total:", store.get("A-1001").total)
    print("charged total:", gateway.charged_total())
    print("charges:", gateway.charge_count())


if __name__ == "__main__":
    main()
