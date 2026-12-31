# Latest Amazon Linux 2023 AMI, looked up automatically
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# Web traffic in, nothing else. No SSH rule at all.
resource "aws_security_group" "app" {
  name        = "landing-zone-app-sg"
  description = "Allow HTTP in, all out"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTPS outbound only"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "landing-zone-app-sg" }
}

resource "aws_instance" "app" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = "t3.micro"
  ebs_optimized               = true
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.app.name
  associate_public_ip_address = true

  metadata_options {
    http_tokens   = "required" # enforces IMDSv2
    http_endpoint = "enabled"
  }

  root_block_device {
    encrypted   = true
    volume_size = 8
  }

  user_data = <<-EOF
    #!/bin/bash
    dnf install -y python3-pip
    pip3 install flask boto3
    cat > /opt/app.py <<'PY'
    import boto3, uuid
    from flask import Flask, jsonify
    app = Flask(__name__)
    table = boto3.resource("dynamodb", region_name="us-east-2").Table("landing-zone-app-table")

    @app.route("/")
    def home():
        item_id = str(uuid.uuid4())
        table.put_item(Item={"id": item_id})
        return jsonify(message="Hello from the landing zone", wrote_item=item_id)
    PY
    nohup python3 -m flask --app /opt/app.py run --host 0.0.0.0 --port 80 > /var/log/app.log 2>&1 &
  EOF

  tags = { Name = "landing-zone-app" }
}

output "app_public_ip" {
  value = aws_instance.app.public_ip
}