data "aws_caller_identity" "me" {}

locals {
  # Bucket cree en CLI : le Learner Lab bloque la lecture de ses reglages par Terraform
  bucket_name = "shopops-incidents-${data.aws_caller_identity.me.account_id}"
}

# Topic SNS qui reçoit les alarmes CloudWatch
resource "aws_sns_topic" "alerts" {
  name = "shopops-alerts"
}

# Code Lambda zippé automatiquement
data "archive_file" "lambda" {
  type        = "zip"
  source_file = "${path.module}/../lambda/incident_handler.py"
  output_path = "/tmp/incident_handler.zip"
}

resource "aws_lambda_function" "incident" {
  function_name    = "shopops-incident-handler"
  role             = data.aws_iam_role.lab_role.arn
  runtime          = "python3.12"
  handler          = "incident_handler.handler"
  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256
  timeout          = 30

  environment {
    variables = {
      INCIDENTS_TABLE = aws_dynamodb_table.incidents.name
      ARCHIVE_BUCKET  = local.bucket_name
    }
  }
}

# Autorise SNS à appeler la Lambda
resource "aws_lambda_permission" "sns" {
  statement_id  = "AllowSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.incident.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.alerts.arn
}

resource "aws_sns_topic_subscription" "lambda" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.incident.arn
}

# Alarme CloudWatch : CPU moyen des nœuds EKS > 75 %
resource "aws_cloudwatch_metric_alarm" "node_cpu" {
  alarm_name          = "shopops-node-cpu-high"
  alarm_description   = "CPU des noeuds EKS superieur a 75 pourcent"
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 1
  threshold           = 75
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    AutoScalingGroupName = aws_eks_node_group.workers.resources[0].autoscaling_groups[0].name
  }
}

output "incidents_bucket" {
  value = local.bucket_name
}
