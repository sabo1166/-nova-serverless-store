import json
from decimal import Decimal

import pytest

from conftest import api_event


@pytest.fixture
def orders_handler(aws):
    aws.tables.products.put_item(Item={"id": "p-1", "name": "Widget", "price": Decimal("10.50")})
    aws.tables.products.put_item(Item={"id": "p-2", "name": "Gadget", "price": Decimal("4")})
    return aws.load("nova-orders")


def fill_cart(aws, user="user-1"):
    aws.tables.cart.put_item(Item={"user_id": user, "product_id": "p-1", "quantity": 2})
    aws.tables.cart.put_item(Item={"user_id": user, "product_id": "p-2", "quantity": 1})


def test_empty_cart_cannot_checkout(orders_handler):
    result = orders_handler.handler(api_event("POST /orders"), None)

    assert result["statusCode"] == 400


def test_checkout_creates_pending_order_queues_it_and_clears_cart(aws, orders_handler):
    fill_cart(aws)

    result = orders_handler.handler(api_event("POST /orders"), None)

    assert result["statusCode"] == 201
    order = json.loads(result["body"])
    assert order["status"] == "PENDING"
    assert order["total"] == 25  # 2 * 10.50 + 1 * 4, computed from the products table

    stored = aws.tables.orders.get_item(Key={"user_id": "user-1", "order_id": order["order_id"]})["Item"]
    assert stored["status"] == "PENDING"

    messages = aws.sqs.receive_message(QueueUrl=aws.queue_url, MaxNumberOfMessages=10).get("Messages", [])
    assert len(messages) == 1
    assert json.loads(messages[0]["Body"])["order_id"] == order["order_id"]

    assert aws.tables.cart.scan()["Items"] == []


def test_list_orders_only_returns_own_orders(aws, orders_handler):
    fill_cart(aws, user="alice")
    orders_handler.handler(api_event("POST /orders", user="alice"), None)

    mine = json.loads(orders_handler.handler(api_event("GET /orders", user="alice"), None)["body"])["orders"]
    theirs = json.loads(orders_handler.handler(api_event("GET /orders", user="bob"), None)["body"])["orders"]

    assert len(mine) == 1
    assert theirs == []


def test_checkout_fails_if_product_was_removed(aws, orders_handler):
    fill_cart(aws)
    aws.tables.products.delete_item(Key={"id": "p-2"})

    result = orders_handler.handler(api_event("POST /orders"), None)

    assert result["statusCode"] == 409
    assert aws.tables.orders.scan()["Items"] == []
