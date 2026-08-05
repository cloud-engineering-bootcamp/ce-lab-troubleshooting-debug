# Scenario 3 Solution - Application Crashes After 30 Seconds

## Problem

The Node.js application starts, retries for approximately 30 seconds, then exits with `Cannot connect to database`.

## M2.08 Context

The intended dependency path is:

```text
Application EC2 with sg-app-tier
        |
        | TCP 3306
        v
Database EC2 with sg-database
```

The database SG should accept MySQL 3306 only from `sg-app-tier`.

## Confirmed/Selected Root Cause

The database security group is missing the inbound TCP 3306 rule from `sg-app-tier`, or the rule references the wrong group.

## Diagnosis

```bash
export AWS_REGION=us-east-1
export APP_INSTANCE_ID=i-REPLACE_ME
export DB_INSTANCE_ID=i-REPLACE_ME
export APP_SG_ID=sg-REPLACE_ME
export DB_SG_ID=sg-REPLACE_ME
export DB_PRIVATE_IP=REPLACE_ME

# On application EC2
sudo systemctl status cloudbootcamp-app --no-pager
sudo journalctl -u cloudbootcamp-app --since '-10 minutes' --no-pager
sudo systemctl show cloudbootcamp-app --property=Environment --no-pager
nc -zvw5 "$DB_PRIVATE_IP" 3306

# CloudWatch
aws logs tail /cloudbootcamp/m209/application \
  --region "$AWS_REGION" \
  --since 15m

# Confirm app SG is attached
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$APP_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].SecurityGroups' \
  --output json

# Confirm DB address and SG
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$DB_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{
    State:State.Name,
    PrivateIp:PrivateIpAddress,
    SGs:SecurityGroups
  }' \
  --output json

aws ec2 describe-security-groups \
  --region "$AWS_REGION" \
  --group-ids "$DB_SG_ID" \
  --query 'SecurityGroups[0].IpPermissions' \
  --output json
```

Interpretation:

- Timeout: inspect SG, NACL, route, and target IP.
- Connection refused: inspect MySQL listener/service.
- Access denied: network works; inspect credentials and grants.
- DNS not found: inspect `DB_HOST` and VPC DNS.

## Fix

Create the precise SG-to-SG permission:

```bash
cat > /tmp/db-mysql-ingress.json <<EOF
[
  {
    "IpProtocol": "tcp",
    "FromPort": 3306,
    "ToPort": 3306,
    "UserIdGroupPairs": [
      {
        "GroupId": "$APP_SG_ID",
        "Description": "MySQL from application tier"
      }
    ]
  }
]
EOF

aws ec2 authorize-security-group-ingress \
  --region "$AWS_REGION" \
  --group-id "$DB_SG_ID" \
  --ip-permissions file:///tmp/db-mysql-ingress.json
```

Never open MySQL to `0.0.0.0/0`.

On the database instance, verify the server:

```bash
sudo systemctl status mysqld --no-pager || sudo systemctl status mariadb --no-pager
sudo ss -lntp | grep ':3306'
```

The application should use the database private IP or private DNS:

```text
DB_HOST=<private IP/private DNS>
DB_PORT=3306
```

Restart and wait beyond the original crash period:

```bash
sudo systemctl restart cloudbootcamp-app
sleep 35
sudo systemctl is-active cloudbootcamp-app
sudo journalctl -u cloudbootcamp-app --since '-2 minutes' --no-pager
curl -v http://127.0.0.1:8080/health
```

## Verification

Expected:

- `nc` to the DB private IP on 3306 succeeds.
- The application remains `active` after 35 seconds.
- Application logs show successful database connection.
- Health endpoint returns HTTP 200.

## Actual Evidence

```text
Crash/log before fix:
[PASTE OUTPUT]

Database SG before:
[PASTE OUTPUT]

Rule added:
[PASTE OUTPUT]

Application after 35 seconds:
[PASTE OUTPUT]
```

## Prevention

- Define SG-to-SG dependencies in Infrastructure as Code.
- Add an application readiness/health endpoint.
- Emit database connection failures to CloudWatch Logs.
- Alert on repeated service restarts.
- Keep database host, port, credentials, and secrets in controlled configuration or a secrets service.
- Test connectivity before application startup completes.
