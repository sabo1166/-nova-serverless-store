import json
import logging
import os

import boto3
from botocore.exceptions import ClientError

from common import json_default

logger = logging.getLogger()
logger.setLevel(logging.INFO)

orders = boto3.resource("dynamodb").Table(os.environ["TABLE_ORDERS"])
events = boto3.client("events")
EVENT_BUS_NAME = os.environ["EVENT_BUS_NAME"]


def process(message):
    order_id = message["order_id"]
    uid = message["user_id"]

    try:
        orders.update_item(
            Key={"user_id": uid, "order_id": order_id},
            UpdateExpression="SET #s = :confirmed",
            ConditionExpression="attribute_exists(order_id)",
            ExpressionAttributeNames={"#s": "status"},
            ExpressionAttributeValues={":confirmed": "CONFIRMED"},
        )
    except ClientError as exc:
        if exc.response["Error"]["Code"] == "ConditionalCheckFailedException":
            # Order does not exist: retrying will never help, so drop it.
            logger.error("Order %s for user %s not found; dropping message", order_id, uid)
            return
        raise

    result = events.put_events(
        Entries=[
            {
                "EventBusName": EVENT_BUS_NAME,
                "Source": "nova.orders",
                "DetailType": "OrderConfirmed",
                "Detail": json.dumps(message, default=json_default),
            }
        ]
    )
    if result.get("FailedEntryCount"):
        raise RuntimeError(f"EventBridge rejected event for order {order_id}")


def handler(event, context):
    """SQS batch handler. Reports only failed messages so the rest are not retried.

    Delivery is at-least-once, so `process` is idempotent (re-confirming is harmless).
    """
    failures = []
    for record in event.get("Records", []):
        try:
            process(json.loads(record["body"]))
        except Exception:  # noqa: BLE001 - any failure must send the message back to SQS
            logger.exception("Failed processing message %s", record.get("messageId"))
            failures.append({"itemIdentifier": record["messageId"]})
    return {"batchItemFailures": failures}
