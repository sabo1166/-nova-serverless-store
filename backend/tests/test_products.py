import json
from decimal import Decimal

from conftest import api_event


def seed(aws):
    aws.tables.products.put_item(Item={"id": "p-1", "name": "Widget", "description": "d", "price": Decimal("9.99")})


def test_list_products(aws):
    seed(aws)
    handler = aws.load("nova-products")

    result = handler.handler(api_event("GET /products"), None)

    assert result["statusCode"] == 200
    products = json.loads(result["body"])["products"]
    assert [p["id"] for p in products] == ["p-1"]
    assert products[0]["price"] == 9.99


def test_get_product(aws):
    seed(aws)
    handler = aws.load("nova-products")

    result = handler.handler(api_event("GET /products/{id}", path_params={"id": "p-1"}), None)

    assert result["statusCode"] == 200
    assert json.loads(result["body"])["name"] == "Widget"


def test_get_unknown_product_returns_404(aws):
    handler = aws.load("nova-products")

    result = handler.handler(api_event("GET /products/{id}", path_params={"id": "nope"}), None)

    assert result["statusCode"] == 404
