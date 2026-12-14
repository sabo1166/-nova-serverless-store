import os

import boto3
from boto3.dynamodb.conditions import Key

from common import json_body, response, user_id

dynamodb = boto3.resource("dynamodb")
cart = dynamodb.Table(os.environ["TABLE_CART"])
products = dynamodb.Table(os.environ["TABLE_PRODUCTS"])

MAX_QUANTITY = 99


def get_cart(uid):
    items = cart.query(KeyConditionExpression=Key("user_id").eq(uid)).get("Items", [])
    return response(200, {"items": [{"product_id": i["product_id"], "quantity": i["quantity"]} for i in items]})


def add_to_cart(uid, event):
    try:
        body = json_body(event)
        product_id = body.get("product_id")
        quantity = body.get("quantity", 1)
        if not isinstance(product_id, str) or not product_id:
            raise ValueError("product_id is required")
        if isinstance(quantity, bool) or not isinstance(quantity, int) or not 1 <= quantity <= MAX_QUANTITY:
            raise ValueError(f"quantity must be an integer between 1 and {MAX_QUANTITY}")
    except ValueError as exc:
        return response(400, {"message": str(exc)})

    if not products.get_item(Key={"id": product_id}).get("Item"):
        return response(404, {"message": "Product not found"})

    cart.put_item(Item={"user_id": uid, "product_id": product_id, "quantity": quantity})
    return response(200, {"product_id": product_id, "quantity": quantity})


def remove_from_cart(uid, event):
    product_id = event["pathParameters"]["product_id"]
    cart.delete_item(Key={"user_id": uid, "product_id": product_id})
    return response(204)


def handler(event, context):
    route = event.get("routeKey")
    uid = user_id(event)

    if route == "GET /cart":
        return get_cart(uid)
    if route == "POST /cart":
        return add_to_cart(uid, event)
    if route == "DELETE /cart/{product_id}":
        return remove_from_cart(uid, event)

    return response(404, {"message": "Not found"})
