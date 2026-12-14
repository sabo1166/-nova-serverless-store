"""Helpers shared by all Lambda functions (bundled into each package by Terraform)."""
import decimal
import json


def json_default(value):
    """Serialize DynamoDB Decimals as int/float."""
    if isinstance(value, decimal.Decimal):
        return int(value) if value == value.to_integral_value() else float(value)
    raise TypeError(f"Cannot serialize {type(value)}")


def response(status, body=None):
    return {
        "statusCode": status,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body if body is not None else {}, default=json_default),
    }


def user_id(event):
    """Cognito user id (sub claim) validated by the API Gateway JWT authorizer."""
    return event["requestContext"]["authorizer"]["jwt"]["claims"]["sub"]


def json_body(event):
    """Parse the JSON request body; raise ValueError on bad input."""
    raw = event.get("body")
    if not raw:
        raise ValueError("Request body is required")
    try:
        data = json.loads(raw)
    except json.JSONDecodeError as exc:
        raise ValueError("Request body must be valid JSON") from exc
    if not isinstance(data, dict):
        raise ValueError("Request body must be a JSON object")
    return data
