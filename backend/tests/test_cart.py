import json
from decimal import Decimal

import pytest

from conftest import api_event


@pytest.fixture
def cart_handler(aws):
    aws.tables.products.put_item(Item={"id": "p-1", "name": "Widget", "price": Decimal("5")})
    return aws.load("nova-cart")


def test_add_and_get_cart(cart_handler):
    added = cart_handler.handler(api_event("POST /cart", body={"product_id": "p-1", "quantity": 2}), None)
    assert added["statusCode"] == 200

    result = cart_handler.handler(api_event("GET /cart"), None)
    assert json.loads(result["body"])["items"] == [{"product_id": "p-1", "quantity": 2}]


def test_cart_is_per_user(cart_handler):
    cart_handler.handler(api_event("POST /cart", user="alice", body={"product_id": "p-1", "quantity": 1}), None)

    result = cart_handler.handler(api_event("GET /cart", user="bob"), None)

    assert json.loads(result["body"])["items"] == []


@pytest.mark.parametrize("quantity", [0, -1, 100, "3", 1.5, True])
def test_invalid_quantity_is_rejected(cart_handler, quantity):
    result = cart_handler.handler(api_event("POST /cart", body={"product_id": "p-1", "quantity": quantity}), None)

    assert result["statusCode"] == 400


def test_unknown_product_is_rejected(cart_handler):
    result = cart_handler.handler(api_event("POST /cart", body={"product_id": "missing", "quantity": 1}), None)

    assert result["statusCode"] == 404


def test_missing_body_is_rejected(cart_handler):
    result = cart_handler.handler(api_event("POST /cart"), None)

    assert result["statusCode"] == 400


def test_remove_from_cart(cart_handler):
    cart_handler.handler(api_event("POST /cart", body={"product_id": "p-1", "quantity": 1}), None)

    removed = cart_handler.handler(
        api_event("DELETE /cart/{product_id}", path_params={"product_id": "p-1"}), None
    )

    assert removed["statusCode"] == 204
    result = cart_handler.handler(api_event("GET /cart"), None)
    assert json.loads(result["body"])["items"] == []
