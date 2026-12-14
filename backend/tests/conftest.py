"""Test harness: runs the real handlers against moto's in-memory AWS (no network, no real AWS)."""
import importlib.util
import json
import sys
from pathlib import Path
from types import SimpleNamespace

import boto3
import pytest
from moto import mock_aws

BACKEND = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BACKEND / "common"))


def _create_table(ddb, name, hash_key, range_key=None):
    schema = [{"AttributeName": hash_key, "KeyType": "HASH"}]
    attrs = [{"AttributeName": hash_key, "AttributeType": "S"}]
    if range_key:
        schema.append({"AttributeName": range_key, "KeyType": "RANGE"})
        attrs.append({"AttributeName": range_key, "AttributeType": "S"})
    ddb.create_table(TableName=name, KeySchema=schema, AttributeDefinitions=attrs, BillingMode="PAY_PER_REQUEST")
    return ddb.Table(name)


@pytest.fixture
def aws(monkeypatch):
    for key, value in {
        "AWS_ACCESS_KEY_ID": "testing",
        "AWS_SECRET_ACCESS_KEY": "testing",
        "AWS_SESSION_TOKEN": "testing",
        "AWS_DEFAULT_REGION": "us-east-1",
    }.items():
        monkeypatch.setenv(key, value)

    with mock_aws():
        ddb = boto3.resource("dynamodb")
        tables = SimpleNamespace(
            products=_create_table(ddb, "nova-products", "id"),
            cart=_create_table(ddb, "nova-cart", "user_id", "product_id"),
            orders=_create_table(ddb, "nova-orders", "user_id", "order_id"),
        )
        sqs = boto3.client("sqs")
        queue_url = sqs.create_queue(QueueName="nova-orders-queue")["QueueUrl"]
        boto3.client("events").create_event_bus(Name="NOVA-Order-Events")

        for key, value in {
            "TABLE_PRODUCTS": "nova-products",
            "TABLE_CART": "nova-cart",
            "TABLE_ORDERS": "nova-orders",
            "QUEUE_URL": queue_url,
            "EVENT_BUS_NAME": "NOVA-Order-Events",
        }.items():
            monkeypatch.setenv(key, value)

        def load(function_dir):
            """Import backend/<function_dir>/handler.py fresh, inside the mock."""
            path = BACKEND / function_dir / "handler.py"
            spec = importlib.util.spec_from_file_location(f"test_{function_dir.replace('-', '_')}", path)
            module = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(module)
            return module

        yield SimpleNamespace(tables=tables, sqs=sqs, queue_url=queue_url, load=load)


def api_event(route, user="user-1", body=None, path_params=None):
    """Build an API Gateway HTTP API (payload v2) event as seen by the Lambdas."""
    return {
        "routeKey": route,
        "pathParameters": path_params or {},
        "body": json.dumps(body) if body is not None else None,
        "requestContext": {"authorizer": {"jwt": {"claims": {"sub": user}}}},
    }
