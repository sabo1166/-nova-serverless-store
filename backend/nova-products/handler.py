import os

import boto3

from common import response

table = boto3.resource("dynamodb").Table(os.environ["TABLE_PRODUCTS"])


def list_products():
    items = []
    kwargs = {}
    while True:
        page = table.scan(**kwargs)
        items.extend(page.get("Items", []))
        if "LastEvaluatedKey" not in page:
            return items
        kwargs["ExclusiveStartKey"] = page["LastEvaluatedKey"]


def handler(event, context):
    route = event.get("routeKey")

    if route == "GET /products":
        return response(200, {"products": list_products()})

    if route == "GET /products/{id}":
        product_id = event["pathParameters"]["id"]
        item = table.get_item(Key={"id": product_id}).get("Item")
        if not item:
            return response(404, {"message": "Product not found"})
        return response(200, item)

    return response(404, {"message": "Not found"})
