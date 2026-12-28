resource "aws_dynamodb_table" "app" {
  name         = "landing-zone-app-table"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  server_side_encryption {
    enabled = true
  }

  point_in_time_recovery {
    enabled = true
  }

  tags = { Name = "landing-zone-app-table" }
}

# Free private path to DynamoDB, no NAT gateway needed
resource "aws_vpc_endpoint" "dynamodb" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.us-east-2.dynamodb"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.public.id, aws_route_table.private.id]

  tags = { Name = "landing-zone-dynamodb-endpoint" }
}

# Role the app server will assume
data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "app" {
  name               = "landing-zone-app-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json
}

# Lets you connect with SSM Session Manager instead of SSH
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# The app can touch only this one table, and only these actions
data "aws_iam_policy_document" "app_dynamodb" {
  statement {
    actions   = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:Query"]
    resources = [aws_dynamodb_table.app.arn]
  }
}

resource "aws_iam_role_policy" "app_dynamodb" {
  name   = "app-dynamodb-access"
  role   = aws_iam_role.app.id
  policy = data.aws_iam_policy_document.app_dynamodb.json
}

resource "aws_iam_instance_profile" "app" {
  name = "landing-zone-app-profile"
  role = aws_iam_role.app.name
}