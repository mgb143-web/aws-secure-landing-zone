# INTENTIONALLY INSECURE: for demonstrating Checkov only. Never apply.

resource "aws_s3_bucket" "oops" {
  bucket = "mgb143-intentionally-bad-bucket"
}

resource "aws_s3_bucket_public_access_block" "oops" {
  bucket                  = aws_s3_bucket.oops.id
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_security_group" "oops_ssh" {
  name        = "oops-ssh-open"
  description = "SSH open to the world"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_iam_policy" "oops_admin" {
  name = "oops-admin-star"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "*"
      Resource = "*"
    }]
  })
}