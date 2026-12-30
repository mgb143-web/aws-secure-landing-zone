# IAM Roles and Permissions

## landing-zone-app-role (EC2 application server)

**Trust policy:** only the EC2 service can assume this role.

| Permission | Scope | Why |
|---|---|---|
| `dynamodb:GetItem`, `PutItem`, `Query` | The single table `landing-zone-app-table` | The app only reads and writes its own data. No delete, scan, or admin actions. |
| `AmazonSSMManagedInstanceCore` (AWS managed) | Instance management | Allows shell access through SSM Session Manager, so no SSH port or key pair is needed. |

**Design decisions**
- No wildcard (`*`) actions or resources.
- No long-lived access keys. The instance receives temporary credentials through its instance profile.
- IMDSv2 is enforced to reduce the impact of SSRF attacks on the metadata service.

## Human access

- Console and CLI access uses short-lived credentials (`aws login`), not stored access keys.
- MFA is enabled on the sign-in account.
- An account password policy enforces 14+ character passwords with complexity and rotation for any IAM user that gets a console password.

## Known limitation

IAM Access Analyzer could not be enabled because the account sits under an AWS Organizations service control policy (SCP) that explicitly denies it. This is documented rather than worked around.

GuardDuty could not be enabled for the same reason: an organization-level SCP explicitly denies `guardduty:CreateDetector`.

Security Hub could not be enabled: an organization-level SCP explicitly denies `securityhub:EnableSecurityHub`. 