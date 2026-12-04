import json, os, uuid, datetime
import boto3

dynamodb = boto3.resource("dynamodb")
s3 = boto3.client("s3")

TABLE = os.environ["INCIDENTS_TABLE"]
BUCKET = os.environ["ARCHIVE_BUCKET"]

def handler(event, context):
    # SNS envoie le message de l'alarme CloudWatch dans Records[0].Sns.Message
    record = event["Records"][0]["Sns"]
    alarm = json.loads(record["Message"])
    now = datetime.datetime.utcnow().isoformat() + "Z"
    incident_id = str(uuid.uuid4())

    incident = {
        "id": incident_id,
        "alarm": alarm.get("AlarmName", "inconnue"),
        "state": alarm.get("NewStateValue", "inconnu"),
        "reason": alarm.get("NewStateReason", ""),
        "timestamp": now,
    }

    # 1) Enregistrer l'incident dans DynamoDB
    dynamodb.Table(TABLE).put_item(Item=incident)

    # 2) Archiver le rapport JSON dans S3
    s3.put_object(
        Bucket=BUCKET,
        Key=f"incidents/{incident_id}.json",
        Body=json.dumps({**incident, "raw_alarm": alarm}, indent=2),
        ContentType="application/json",
    )
    return {"status": "ok", "incident_id": incident_id}
