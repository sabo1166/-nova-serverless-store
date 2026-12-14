import json
import os
import uuid
from datetime import datetime, timezone
from decimal import Decimal

import boto3
from boto3.dynamodb.conditions import Key

from common import json_default, response, user_id

dynamodb = boto3.resource("dynamodb")
orders = dynamodb.Table(os.environ["TABLE_ORDERS"])
cart = dynamodb.Table(os.environ["TABLE_CART"])
products = dynamodb.Table(os.environ["TABLE_PRODUCTS"])
sqs = boto3.client("sqs")
QUEUE_URL = os.environ["QUEUE_URL"]


def list_orders(uid):
    items = orders.query(KeyConditionExpression=Key("user_id").eq(uid)).get("Items", [])
    items.sort(key=lambda o: o.get("created_at", ""), reverse=True)
    return response(200, {"orders": items})


def create_order(uid):
    cart_items = cart.query(KeyConditionExpression=Key("user_id").eq(uid)).get("Items", [])
    if not cart_items:
        return response(400, {"message": "Cart is empty"})

    # Prices always come from the products table, never from the client.
    lines = []
    total = Decimal("0")
    for entry in cart_items:
        product = products.get_item(Key={"id": entry["product_id"]}).get("Item")
        if not product:
            return response(409, {"message": f"Product {entry['product_id']} is no longer available"})
        quantity = int(entry["quantity"])
        lines.append(
            {
                "product_id": product["id"],
                "name": product["name"],
                "price": product["price"],
                "quantity": quantity,
            }
        )
        total += product["price"] * quantity

    order = {
        "user_id": uid,
        "order_id": str(uuid.uuid4()),
        "items": lines,
        "total": total,
        "status": "PENDING",
        "created_at": datetime.now(timezone.utc).isoformat(),
    }
    orders.put_item(Item=order, ConditionExpression="attribute_not_exists(order_id)")

    sqs.send_message(
        QueueUrl=QUEUE_URL,
        MessageBody=json.dumps(
            {"order_id": order["order_id"], "user_id": uid, "total": total}, default=json_default
        ),
    )

    for entry in cart_items:
        cart.delete_item(Key={"user_id": uid, "product_id": entry["product_id"]})

    return response(201, order)


def handler(event, context):
    route = event.get("routeKey")
    uid = user_id(event)

    if route == "GET /orders":
        return list_orders(uid)
    if route == "POST /orders":
        return create_order(uid)

    return response(404, {"message": "Not found"})
