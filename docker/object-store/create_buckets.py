import os
import sys
import time

import boto3
from botocore.config import Config
from botocore.exceptions import ClientError, EndpointConnectionError


def main() -> int:
    client = boto3.client(
        "s3",
        endpoint_url=os.environ["S3_ENDPOINT"],
        aws_access_key_id=os.environ["AWS_ACCESS_KEY_ID"],
        aws_secret_access_key=os.environ["AWS_SECRET_ACCESS_KEY"],
        region_name=os.environ.get("AWS_REGION", "us-east-1"),
        config=Config(s3={"addressing_style": "path"}),
    )
    buckets = [b.strip() for b in os.environ["S3_BUCKETS"].split(",") if b.strip()]

    for _ in range(30):
        try:
            existing = {b["Name"] for b in client.list_buckets().get("Buckets", [])}
            break
        except (EndpointConnectionError, ClientError):
            time.sleep(2)
    else:
        print("object store unreachable", file=sys.stderr)
        return 1

    for bucket in buckets:
        if bucket in existing:
            print(f"bucket exists: {bucket}")
            continue
        client.create_bucket(Bucket=bucket)
        print(f"bucket created: {bucket}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
