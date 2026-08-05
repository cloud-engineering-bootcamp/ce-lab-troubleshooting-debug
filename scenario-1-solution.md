# Scenario 1 Solution - Cannot SSH to Instance

## Problem

The instance is running, `sg-bastion` appears to allow SSH 22 from the administrator's `/32` address, but the connection times out.

## M2.08 Context

The bastion host belongs in public subnet `10.0.1.0/24`, uses `sg-bastion`, and should be reached from `YOUR_IP/32` on TCP 22.

## Confirmed/Selected Root Cause

The public subnet route table does not contain an active default route to the VPC Internet Gateway:

```text
0.0.0.0/0 -> igw-xxxxxxxx
```

A correct security group does not compensate for a missing route.

## Diagnosis

```bash
export AWS_REGION=us-east-1
export INSTANCE_ID=i-REPLACE_ME
export PUBLIC_SUBNET_ID=subnet-REPLACE_ME
export ROUTE_TABLE_ID=rtb-REPLACE_ME
export IGW_ID=igw-REPLACE_ME
export SG_ID=sg-REPLACE_ME
export PUBLIC_IP=REPLACE_ME

aws ec2 describe-instance-status \
  --region "$AWS_REGION" \
  --instance-ids "$INSTANCE_ID" \
  --include-all-instances \
  --output table

aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{
    State:State.Name,
    PublicIp:PublicIpAddress,
    Subnet:SubnetId,
    SGs:SecurityGroups
  }' \
  --output json

aws ec2 describe-security-groups \
  --region "$AWS_REGION" \
  --group-ids "$SG_ID" \
  --output json

aws ec2 describe-route-tables \
  --region "$AWS_REGION" \
  --filters "Name=association.subnet-id,Values=$PUBLIC_SUBNET_ID" \
  --query 'RouteTables[].Routes' \
  --output table

aws ec2 describe-internet-gateways \
  --region "$AWS_REGION" \
  --internet-gateway-ids "$IGW_ID" \
  --output json

nc -zvw5 "$PUBLIC_IP" 22
ssh -vvv -o ConnectTimeout=10 -i ~/.ssh/REPLACE.pem ec2-user@"$PUBLIC_IP"
```

## Fix

In a dedicated lab VPC, restore the route:

```bash
aws ec2 create-route \
  --region "$AWS_REGION" \
  --route-table-id "$ROUTE_TABLE_ID" \
  --destination-cidr-block 0.0.0.0/0 \
  --gateway-id "$IGW_ID"
```

If a wrong default route exists:

```bash
aws ec2 replace-route \
  --region "$AWS_REGION" \
  --route-table-id "$ROUTE_TABLE_ID" \
  --destination-cidr-block 0.0.0.0/0 \
  --gateway-id "$IGW_ID"
```

Also confirm the instance has a public IPv4/EIP and the custom NACL allows SSH and return traffic.

## Verification

```bash
aws ec2 describe-route-tables \
  --region "$AWS_REGION" \
  --route-table-ids "$ROUTE_TABLE_ID" \
  --query 'RouteTables[0].Routes' \
  --output table

nc -zvw5 "$PUBLIC_IP" 22
ssh -o ConnectTimeout=10 -i ~/.ssh/REPLACE.pem ec2-user@"$PUBLIC_IP" \
  'hostname; uptime; sudo systemctl is-active sshd'
```

## Actual Evidence

```text
Before:
[PASTE SSH TIMEOUT]

Route-table evidence:
[PASTE OUTPUT]

After:
[PASTE SUCCESSFUL TEST]
```

## Prevention

- Manage VPC routes with Terraform or CloudFormation.
- Restrict route-table changes through IAM.
- Tag route tables by purpose.
- Use AWS Config or a scheduled check to detect missing public-subnet routes.
- Consider Session Manager or EC2 Instance Connect Endpoint to reduce dependence on public SSH.
