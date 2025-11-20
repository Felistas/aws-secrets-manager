import boto3
import json
import secrets
import string
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)

secrets_client = boto3.client('secretsmanager')

def lambda_handler(event, context):
    """
    Secrets Manager rotation Lambda: generates a new random secret
    and stores it as AWSPENDING version.
    """
    secret_arn = event['SecretId']
    token = event['ClientRequestToken']
    step = event['Step']

    logger.info(f"Secret: {secret_arn}, Step: {step}")

    if step == "createSecret":
        create_secret(secret_arn, token)
    elif step == "setSecret":
        set_secret(secret_arn, token)
    elif step == "testSecret":
        test_secret(secret_arn, token)
    elif step == "finishSecret":
        finish_secret(secret_arn, token)
    else:
        raise ValueError(f"Unknown step: {step}")


def create_secret(secret_arn, token):
    """
    Generate a new secret and store it as AWSPENDING.
    """
    try:
        # Check if pending version already exists
        secrets_client.get_secret_value(SecretId=secret_arn, VersionId=token)
        logger.info("Pending secret version already exists")
        return
    except secrets_client.exceptions.ResourceNotFoundException:
        pass

    # Generate a new random password
    alphabet = string.ascii_letters + string.digits + string.punctuation
    new_password = ''.join(secrets.choice(alphabet) for i in range(16))

    # Store it as AWSPENDING
    secrets_client.put_secret_value(
        SecretId=secret_arn,
        ClientRequestToken=token,
        SecretString=json.dumps({"password": new_password}),
        VersionStages=['AWSPENDING']
    )

    logger.info("Created new pending secret version")


def set_secret(secret_arn, token):
    """
    Normally apply the pending secret to your system.
    For now, we just log it.
    """
    secret = secrets_client.get_secret_value(SecretId=secret_arn, VersionId=token)
    new_password = json.loads(secret['SecretString'])['password']
    logger.info(f"Pending secret ready to apply: {new_password}")


def test_secret(secret_arn, token):
    """
    Test the pending secret.
    For now, just log it.
    """
    secret = secrets_client.get_secret_value(SecretId=secret_arn, VersionId=token)
    new_password = json.loads(secret['SecretString'])['password']
    logger.info(f"Testing pending secret: {new_password}")


def finish_secret(secret_arn, token):
    """
    Promote the pending secret to current.
    """
    secrets_client.update_secret_version_stage(
        SecretId=secret_arn,
        VersionStage='AWSCURRENT',
        MoveToVersionId=token
    )
    logger.info("Pending secret promoted to AWSCURRENT")
