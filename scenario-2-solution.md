# Scenario 2 Solution - Website Not Loading Publicly

## Problem

SSH access works and `curl http://localhost:80` succeeds, but the website cannot be reached from the internet.

## M2.08 Context

The web server should use `sg-web-tier`, which permits:

```text
HTTP 80 from 0.0.0.0/0
HTTPS 443 from 0.0.0.0/0
SSH 22 from sg-bastion
```

`sg-app-tier` permits application traffic on 8080 from the web tier and SSH from the bastion, but does not permit public HTTP.

## Confirmed/Selected Root Cause

The web EC2 instance is attached to `sg-app-tier` instead of `sg-web-tier`.

This allows SSH from the bastion and local HTTP, but blocks public TCP 80/443.

## Diagnosis

```bash
export AWS_REGION=us-east-1
export WEB_INSTANCE_ID=i-REPLACE_ME
export WEB_SG_ID=sg-REPLACE_ME
export APP_SG_ID=sg-REPLACE_ME
export WEB_PUBLIC_IP=REPLACE_ME

# On the instance
sudo systemctl status nginx --no-pager || sudo systemctl status httpd --no-pager
curl -v http://127.0.0.1:80/
sudo ss -lntp | grep -E '(:80|:443)\b'

# From AWS CLI
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$WEB_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{
    PublicIp:PublicIpAddress,
    Subnet:SubnetId,
    SGs:SecurityGroups
  }' \
  --output json

aws ec2 describe-security-groups \
  --region "$AWS_REGION" \
  --group-ids "$WEB_SG_ID" "$APP_SG_ID" \
  --query 'SecurityGroups[].{
    GroupId:GroupId,
    GroupName:GroupName,
    Ingress:IpPermissions
  }' \
  --output json

# From workstation
nc -zvw5 "$WEB_PUBLIC_IP" 80
curl -v --connect-timeout 10 "http://$WEB_PUBLIC_IP/"
```

## Fix

Attach the intended web-tier security group:

```bash
aws ec2 modify-instance-attribute \
  --region "$AWS_REGION" \
  --instance-id "$WEB_INSTANCE_ID" \
  --groups "$WEB_SG_ID"
```

`--groups` sets the full group list. Include any other group that must remain attached.

If TCP 80 is missing from `sg-web-tier`, add it once:

```bash
aws ec2 authorize-security-group-ingress \
  --region "$AWS_REGION" \
  --group-id "$WEB_SG_ID" \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0
```

## M2.08 Placement Check

M2.08's diagram places the web EC2 in the private subnet although it is described as public. Confirm that the actual web EC2 has:

- A public IPv4/EIP
- A subnet route `0.0.0.0/0 -> Internet Gateway`
- The correct public-subnet association

If it is in the private subnet, launch a replacement in the public subnet for this direct-public lab design. Do not make the shared application/database private subnet public merely to expose the web server.

## Verification

```bash
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$WEB_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].SecurityGroups' \
  --output table

nc -zvw5 "$WEB_PUBLIC_IP" 80
curl -v --connect-timeout 10 "http://$WEB_PUBLIC_IP/"
```

Expected result: open TCP 80 and HTTP 200 from outside the VPC.

## Actual Evidence

```text
Local success:
[PASTE OUTPUT]

Wrong attached group:
[PASTE OUTPUT]

Public failure:
[PASTE OUTPUT]

Public success after fix:
[PASTE OUTPUT]
```

## Prevention

- Attach SGs by Terraform resource reference rather than copied IDs.
- Tag security groups by tier and purpose.
- Add an automated HTTP health check.
- Use a public load balancer with private web/application targets for production.
- Review SG attachments as well as SG rule contents.
