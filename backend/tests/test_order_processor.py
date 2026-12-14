import json
from decimal import Decimal

import pytest


class FakeEvents:
    def __init__(self, fail=False):
        self.entries = []
        self.fail = fail

    def put_events(self, Entries):  # noqa: N803 - mirrors the boto3 signature
        if self.fail:
            raise RuntimeError("EventBridge unavailable")
        self.entries.extend(Entries)
        return {"FailedEntryCount": 0, "Entries": [{} for _ in Entries]}


def sqs_event(*messages):
    return {"Records": [{"messageId": f"m{i}", "body": json.dumps(m)} for i, m in enumerate(messages)]}


@pytest.fixture
def processor(aws):
    aws.tables.orders.put_item(
        Item={"user_id": "user-1", "order_id": "o-1", "status": "PENDING", "total": Decimal("25")}
    )
    module = aws.load("nova-order-processor")
    module.events = FakeEvents()
    return module


def test_confirms_order_and_emits_event(aws, processor):
    result = processor.handler(sqs_event({"order_id": "o-1", "user_id": "user-1", "total": 25}), None)

    assert result == {"batchItemFailures": []}
    stored = aws.tables.orders.get_item(Key={"user_id": "user-1", "order_id": "o-1"})["Item"]
    assert stored["status"] == "CONFIRMED"
    assert len(processor.events.entries) == 1
    entry = processor.events.entries[0]
    assert entry["Source"] == "nova.orders"
    assert entry["DetailType"] == "OrderConfirmed"
    assert entry["EventBusName"] == "NOVA-Order-Events"


def test_processing_is_idempotent(processor):
    message = {"order_id": "o-1", "user_id": "user-1", "total": 25}

    first = processor.handler(sqs_event(message), None)
    second = processor.handler(sqs_event(message), None)

    assert first == second == {"batchItemFailures": []}


def test_unknown_order_is_dropped_not_retried(aws, processor):
    result = processor.handler(sqs_event({"order_id": "ghost", "user_id": "user-1", "total": 1}), None)

    assert result == {"batchItemFailures": []}
    assert processor.events.entries == []
    assert aws.tables.orders.get_item(Key={"user_id": "user-1", "order_id": "ghost"}).get("Item") is None


def test_only_failed_messages_are_reported(processor):
    good = {"order_id": "o-1", "user_id": "user-1", "total": 25}
    bad = {"user_id": "user-1"}  # missing order_id -> KeyError

    result = processor.handler(sqs_event(good, bad), None)

    assert result == {"batchItemFailures": [{"itemIdentifier": "m1"}]}


def test_event_bus_failure_is_retried(processor):
    processor.events = FakeEvents(fail=True)

    result = processor.handler(sqs_event({"order_id": "o-1", "user_id": "user-1", "total": 25}), None)

    assert result == {"batchItemFailures": [{"itemIdentifier": "m0"}]}
