resource "aws_s3_bucket" "config" {
  count = var.create_config_bucket ? 1 : 0

  bucket = var.config_bucket_name
  tags   = var.tags
}

# The AWS managed key is the default; pass config_bucket_kms_key_arn to use a
# customer managed key.
#trivy:ignore:AWS-0132
resource "aws_s3_bucket_server_side_encryption_configuration" "config" {
  count = var.create_config_bucket ? 1 : 0

  bucket = aws_s3_bucket.config[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.config_bucket_kms_key_arn
    }
  }
}

resource "aws_s3_bucket_versioning" "config" {
  count = var.create_config_bucket ? 1 : 0

  bucket = aws_s3_bucket.config[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "config" {
  count = var.create_config_bucket ? 1 : 0

  bucket                  = aws_s3_bucket.config[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Read back through a data source: passing the secret straight from the module
# into the template did not work when this was first written.
data "aws_secretsmanager_secret_version" "password" {
  count = var.load_default_config ? 1 : 0

  secret_id = module.fortigate_password[0].secret_arn
}

resource "aws_s3_object" "default_config" {
  count = var.load_default_config ? 1 : 0

  bucket = var.config_bucket_name
  key    = var.config_bucket_config_file

  content = templatefile("${path.module}/config.tpl", {
    password   = data.aws_secretsmanager_secret_version.password[0].secret_string
    interfaces = var.network_interfaces
  })

  depends_on = [aws_s3_bucket.config]
}
