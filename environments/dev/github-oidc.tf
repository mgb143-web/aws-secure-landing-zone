resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}

data "aws_iam_policy_document" "github_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:mgb143-web@*/aws-secure-landing-zone@*:*"]
    }
  }
}

resource "aws_iam_role" "github_actions" {
  name               = "landing-zone-github-actions"
  assume_role_policy = data.aws_iam_policy_document.github_assume.json
}

# Read-only: the pipeline can plan but not change anything
resource "aws_iam_role_policy_attachment" "github_readonly" {
  role       = aws_iam_role.github_actions.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# Needed so `terraform plan` can read and lock remote state
data "aws_iam_policy_document" "github_state" {
  statement {
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["arn:aws:s3:::mgb143-tfstate-landing-zone/dev/*"]
  }
  statement {
    actions   = ["s3:ListBucket"]
    resources = ["arn:aws:s3:::mgb143-tfstate-landing-zone"]
  }
}

resource "aws_iam_role_policy" "github_state" {
  name   = "state-access"
  role   = aws_iam_role.github_actions.id
  policy = data.aws_iam_policy_document.github_state.json
}

output "github_actions_role_arn" {
  value = aws_iam_role.github_actions.arn
}