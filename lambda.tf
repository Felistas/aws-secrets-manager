# Package the Lambda function code into a zip file
data "archive_file" "rotation_lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/source/rotate_secret.py"
  output_path = "${path.module}/secret_rotation.zip"
}

# Lambda function to handle automatic secret rotation
# TODO: Have one lambda that rotates multiple secrets instead of having a lambda per secret.
resource "aws_lambda_function" "secret_rotation" {
  function_name = "${var.environment}-${var.service_name}-${var.name}-secret-rotation"
  role          = aws_iam_role.lambda_exec.arn
  handler       = "rotate_secret.lambda_handler"
  runtime       = "python3.11"
  timeout       = 60

  filename         = data.archive_file.rotation_lambda_zip.output_path
  source_code_hash = data.archive_file.rotation_lambda_zip.output_base64sha256
}

# Lambda IAM role for execution
resource "aws_iam_role" "lambda_exec" {
  name = "${var.environment}-${var.service_name}-${var.name}-lambda-secret-rotation-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# Attach inline policy to Lambda role with permissions for Secrets Manager and CloudWatch Logs
resource "aws_iam_role_policy" "lambda_policy" {
  role = aws_iam_role.lambda_exec.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:PutSecretValue",
          "secretsmanager:UpdateSecretVersionStage"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      }
    ]
  })
}

# Allow Secrets Manager to invoke the Lambda function for automatic rotation
resource "aws_lambda_permission" "allow_secrets_manager" {
  statement_id  = "AllowExecutionFromSecretsManager"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.secret_rotation.function_name
  principal     = "secretsmanager.amazonaws.com"

  source_arn = aws_secretsmanager_secret.this.arn
}
