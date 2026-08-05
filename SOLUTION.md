# Lab M2.09 - Troubleshooting and Debugging Solution

**Name:** Hafiz Abdul Quddus
**Date:** 05-08-2026
**Previous Lab:** [M2.08 - Architecture Documentation and Diagrams](https://github.com/HafizAQ/ce-lab-architecture-documentation)
**Target Repository:** `ce-lab-troubleshooting`

---

## 1. Objective

The objective is to diagnose and fix three intentionally broken AWS deployment scenarios by following a repeatable troubleshooting process, collecting evidence, changing one variable at a time, verifying the repair, and documenting the result.

The solution also demonstrates how EC2, VPC routing, security groups, operating-system services, application logs, and CloudWatch Logs work together during incident investigation.

---

## 2. Relevant Information Recovered from M2.08

### 2.1 AWS topology

The previous lab documented four EC2 instances inside one VPC:

| Tier           | Instance       | Type          | Subnet intent | Security group  | Service/port       |
| -------------- | -------------- | ------------- | ------------- | --------------- | ------------------ |
| Administration | Bastion Host   | `t3.small`  | Public        | `sg-bastion`  | SSH 22             |
| Presentation   | Web Server     | `t3.small`  | Public-facing | `sg-web-tier` | HTTP 80, HTTPS 443 |
| Application    | Node.js Server | `t3.medium` | Private       | `sg-app-tier` | TCP 8080           |
| Data           | MySQL Server   | `t3.medium` | Private       | `sg-database` | MySQL 3306         |

Network resources:

| Resource           | M2.08 configuration              |
| ------------------ | -------------------------------- |
| VPC                | `10.0.0.0/16`                  |
| Public subnet      | `10.0.1.0/24`                  |
| Private subnet     | `10.0.2.0/24`                  |
| Availability Zones | One Availability Zone documented |
| Internet Gateway   | Attached to VPC                  |

### 2.2 Intended security rules

> **Naming note:** The `sg-bastion`, `sg-web-tier`, `sg-app-tier`, and `sg-database` terms below are logical labels inherited from M2.08. Substitute the actual security-group IDs (`sg-...`) in all AWS CLI commands.

```text
YOUR_IP/32 --SSH 22--> sg-bastion
sg-bastion --SSH 22--> sg-web-tier
sg-bastion --SSH 22--> sg-app-tier
sg-bastion --SSH 22--> sg-database
0.0.0.0/0 --HTTP 80 / HTTPS 443--> sg-web-tier
sg-web-tier --TCP 8080--> sg-app-tier
sg-app-tier --MySQL 3306--> sg-database
```

Security-group references are preferred for tier-to-tier access because the rule follows the instances associated with the referenced group and does not depend on a fixed private IP.

### 2.3 Important M2.08 inconsistency

The M2.08 diagram places the web server in the subnet labelled `PRIVATE SUBNET 10.0.2.0/24`, while the text describes it as public-facing. This matters because a security group allowing port 80 does not create an internet route or public address.

For this lab, always verify:

```text
Instance network interface
        ↓
Attached security group(s)
        ↓
Subnet association
        ↓
Subnet route table
        ↓
Internet Gateway attachment
        ↓
Public IPv4/EIP
        ↓
Network ACL
        ↓
Operating-system listener
```

---

## 3. Execution Status and Evidence Rules

The old Week 2 resources were deleted before this solution was prepared. Consequently:

- Resource IDs in this document are environment variables, not fabricated IDs.
- Command output blocks labelled **Record actual output** must be completed after execution.
- Screenshots must come from the student's AWS account and terminal.
- The selected root causes are implementation-ready lab faults that match M2.08.
- Do not intentionally break a shared, production, or non-lab route table or security group.

Recommended tags for temporary resources:

```text
Project     = CloudBootcamp
Lab         = M2.09
Environment = Troubleshooting
Owner       = HafizAQ
```

---

## 4. Systematic Troubleshooting Method

Use the same process for every scenario.

### Step 1: Define the symptom precisely

Record:

- Expected result
- Actual result
- Source and destination
- Protocol and port
- Exact error or timeout
- When the issue began
- Last known configuration change

### Step 2: Confirm resource health

```bash
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{
    InstanceId:InstanceId,
    State:State.Name,
    Type:InstanceType,
    VpcId:VpcId,
    SubnetId:SubnetId,
    PrivateIp:PrivateIpAddress,
    PublicIp:PublicIpAddress,
    SecurityGroups:SecurityGroups,
    IamProfile:IamInstanceProfile.Arn
  }' \
  --output json

aws ec2 describe-instance-status \
  --region "$AWS_REGION" \
  --instance-ids "$INSTANCE_ID" \
  --include-all-instances \
  --output table
```

Both EC2 status checks should be `ok` before investigating the application.

### Step 3: Test each layer

1. **AWS resource state:** EC2 running and status checks passing.
2. **Addressing:** correct public/private IP and DNS.
3. **Routing:** correct subnet and route-table association.
4. **Filtering:** security groups and network ACLs.
5. **Host firewall:** `firewalld`, `nftables`, or `iptables`.
6. **Listener:** process bound to the expected address and port.
7. **Service:** systemd state and recent journal entries.
8. **Application dependency:** DNS, port, credentials, configuration.

### Step 4: Form one hypothesis

Example:

```text
Hypothesis: The SSH security group is correct, but the subnet has no default route to the Internet Gateway.
```

### Step 5: Make one controlled change

Capture the before state, apply one fix, and avoid changing security groups, routes, application code, and services simultaneously.

### Step 6: Verify from both sides

- Test from the original client.
- Test locally on the instance.
- Check logs after the test.
- Confirm the fix survives a service restart where applicable.

### Step 7: Document and preserve rollback information

Record the old value, new value, command, time, result, and rollback command.

A detailed reusable method is provided in [`TROUBLESHOOTING-GUIDE.md`](TROUBLESHOOTING-GUIDE.md).

---

## 5. Set Environment Variables

Replace every placeholder with the value from the M2.09 environment.

```bash
export AWS_REGION=us-east-1

export BASTION_INSTANCE_ID=i-REPLACE_ME
export WEB_INSTANCE_ID=i-REPLACE_ME
export APP_INSTANCE_ID=i-REPLACE_ME
export DB_INSTANCE_ID=i-REPLACE_ME

export BASTION_SG_ID=sg-REPLACE_ME
export WEB_SG_ID=sg-REPLACE_ME
export APP_SG_ID=sg-REPLACE_ME
export DB_SG_ID=sg-REPLACE_ME

export PUBLIC_SUBNET_ID=subnet-REPLACE_ME
export PRIVATE_SUBNET_ID=subnet-REPLACE_ME
export PUBLIC_ROUTE_TABLE_ID=rtb-REPLACE_ME
export IGW_ID=igw-REPLACE_ME

export BASTION_PUBLIC_IP=REPLACE_ME
export WEB_PUBLIC_IP=REPLACE_ME
export APP_PRIVATE_IP=REPLACE_ME
export DB_PRIVATE_IP=REPLACE_ME
```

Validate access to the correct AWS account:

```bash
aws sts get-caller-identity
aws configure get region
```

Find project resources by tag:

```bash
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --filters \
    "Name=tag:Project,Values=CloudBootcamp" \
    "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query 'Reservations[].Instances[].{
    Name:Tags[?Key==`Name`]|[0].Value,
    InstanceId:InstanceId,
    Type:InstanceType,
    State:State.Name,
    Subnet:SubnetId,
    PrivateIp:PrivateIpAddress,
    PublicIp:PublicIpAddress,
    SGs:SecurityGroups[].GroupId
  }' \
  --output table
```

---

## 6. Baseline Evidence Before Making Changes

### 6.1 Instances and status checks

```bash
aws ec2 describe-instance-status \
  --region "$AWS_REGION" \
  --instance-ids \
    "$BASTION_INSTANCE_ID" \
    "$WEB_INSTANCE_ID" \
    "$APP_INSTANCE_ID" \
    "$DB_INSTANCE_ID" \
  --include-all-instances \
  --output table
```

### 6.2 Attached security groups

```bash
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$WEB_INSTANCE_ID" "$APP_INSTANCE_ID" "$DB_INSTANCE_ID" \
  --query 'Reservations[].Instances[].{
    InstanceId:InstanceId,
    Name:Tags[?Key==`Name`]|[0].Value,
    SecurityGroups:SecurityGroups
  }' \
  --output json
```

### 6.3 Security-group rules

```bash
aws ec2 describe-security-groups \
  --region "$AWS_REGION" \
  --group-ids \
    "$BASTION_SG_ID" \
    "$WEB_SG_ID" \
    "$APP_SG_ID" \
    "$DB_SG_ID" \
  --query 'SecurityGroups[].{
    GroupId:GroupId,
    GroupName:GroupName,
    Ingress:IpPermissions,
    Egress:IpPermissionsEgress
  }' \
  --output json
```

### 6.4 Subnet route table

```bash
aws ec2 describe-route-tables \
  --region "$AWS_REGION" \
  --filters "Name=association.subnet-id,Values=$PUBLIC_SUBNET_ID" \
  --query 'RouteTables[].{
    RouteTableId:RouteTableId,
    Associations:Associations,
    Routes:Routes
  }' \
  --output json
```

If no route table is returned, the subnet is using the VPC's main route table:

```bash
VPC_ID=$(aws ec2 describe-subnets \
  --region "$AWS_REGION" \
  --subnet-ids "$PUBLIC_SUBNET_ID" \
  --query 'Subnets[0].VpcId' \
  --output text)

aws ec2 describe-route-tables \
  --region "$AWS_REGION" \
  --filters \
    "Name=vpc-id,Values=$VPC_ID" \
    "Name=association.main,Values=true" \
  --output json
```

### 6.5 Internet Gateway attachment

```bash
aws ec2 describe-internet-gateways \
  --region "$AWS_REGION" \
  --internet-gateway-ids "$IGW_ID" \
  --output json
```

### 6.6 Network ACL

```bash
aws ec2 describe-network-acls \
  --region "$AWS_REGION" \
  --filters "Name=association.subnet-id,Values=$PUBLIC_SUBNET_ID" \
  --query 'NetworkAcls[].{
    NetworkAclId:NetworkAclId,
    IsDefault:IsDefault,
    Entries:Entries
  }' \
  --output json
```

Network ACLs are stateless. A custom ACL must permit the requested inbound port and the corresponding return traffic. Security groups are stateful.

---

## 7. CloudWatch Logs for Debugging

The CloudWatch unified agent can collect operating-system and application logs from EC2. The instance profile must contain permissions equivalent to `CloudWatchAgentServerPolicy`.

### 7.1 Install the unified agent on Amazon Linux

```bash
sudo dnf install -y amazon-cloudwatch-agent || \
sudo yum install -y amazon-cloudwatch-agent
```

Copy the supplied configuration:

```bash
sudo cp cloudwatch-agent-config.json \
  /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
```

Start the agent:

```bash
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
  -s
```

Check status:

```bash
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -m ec2 \
  -a status

sudo tail -n 100 \
  /opt/aws/amazon-cloudwatch-agent/logs/amazon-cloudwatch-agent.log
```

### 7.2 View logs from the CLI

```bash
aws logs describe-log-groups \
  --region "$AWS_REGION" \
  --log-group-name-prefix /cloudbootcamp/m209

aws logs tail /cloudbootcamp/m209/application \
  --region "$AWS_REGION" \
  --since 15m

aws logs tail /cloudbootcamp/m209/nginx-error \
  --region "$AWS_REGION" \
  --since 15m
```

For live troubleshooting:

```bash
aws logs tail /cloudbootcamp/m209/application \
  --region "$AWS_REGION" \
  --since 5m \
  --follow
```

---

# 8. Scenario 1 - Cannot SSH to Instance

## 8.1 Symptom

- EC2 state: running
- EC2 status checks: expected to pass
- `sg-bastion` allows TCP 22 from the administrator's current public IP
- SSH attempt times out

Example client test:

```bash
nc -zvw5 "$BASTION_PUBLIC_IP" 22

ssh -vvv \
  -o ConnectTimeout=10 \
  -i ~/.ssh/REPLACE_KEY.pem \
  ec2-user@"$BASTION_PUBLIC_IP"
```

A timeout indicates that the TCP connection is not reaching a listening SSH service or the response cannot return. It is different from `Permission denied`, which normally indicates a username, key, or SSH authorization problem.

## 8.2 Selected root cause

The public subnet's route table does not contain a valid default IPv4 route:

```text
0.0.0.0/0 -> Internet Gateway
```

This explains why the security group can look correct while the connection still times out.

## 8.3 Diagnosis

### Confirm instance address and subnet

```bash
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$BASTION_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{
    State:State.Name,
    PublicIp:PublicIpAddress,
    PrivateIp:PrivateIpAddress,
    SubnetId:SubnetId,
    VpcId:VpcId,
    SecurityGroups:SecurityGroups
  }' \
  --output json
```

Expected prerequisites:

- State is `running`.
- A public IPv4 or Elastic IP exists for direct internet SSH.
- The instance is in `10.0.1.0/24` or the designated public subnet.
- `sg-bastion` is attached.

### Confirm port 22 rule

```bash
aws ec2 describe-security-groups \
  --region "$AWS_REGION" \
  --group-ids "$BASTION_SG_ID" \
  --query 'SecurityGroups[0].IpPermissions' \
  --output json
```

Determine the administrator's current public IPv4 and compare it with the `/32` rule. Do not leave SSH open to `0.0.0.0/0` merely to make the test pass.

### Check the public subnet route

```bash
aws ec2 describe-route-tables \
  --region "$AWS_REGION" \
  --filters "Name=association.subnet-id,Values=$PUBLIC_SUBNET_ID" \
  --query 'RouteTables[].Routes' \
  --output table
```

Broken state:

```text
Destination: 0.0.0.0/0
Target: absent, blackhole, NAT, or incorrect gateway
```

Required direct-public state:

```text
Destination: 0.0.0.0/0
Target: igw-xxxxxxxxxxxxxxxxx
State: active
```

### Check Internet Gateway attachment

```bash
aws ec2 describe-internet-gateways \
  --region "$AWS_REGION" \
  --internet-gateway-ids "$IGW_ID" \
  --query 'InternetGateways[0].Attachments' \
  --output table
```

### Check the network ACL

```bash
aws ec2 describe-network-acls \
  --region "$AWS_REGION" \
  --filters "Name=association.subnet-id,Values=$PUBLIC_SUBNET_ID" \
  --output json
```

A custom ACL must allow inbound TCP 22 from the administrator and return traffic to the client's ephemeral port range. The default ACL allows all traffic.

## 8.4 Fix

Only run these commands against a dedicated lab VPC.

If the Internet Gateway is not attached:

```bash
VPC_ID=$(aws ec2 describe-subnets \
  --region "$AWS_REGION" \
  --subnet-ids "$PUBLIC_SUBNET_ID" \
  --query 'Subnets[0].VpcId' \
  --output text)

aws ec2 attach-internet-gateway \
  --region "$AWS_REGION" \
  --internet-gateway-id "$IGW_ID" \
  --vpc-id "$VPC_ID"
```

Create the missing route:

```bash
aws ec2 create-route \
  --region "$AWS_REGION" \
  --route-table-id "$PUBLIC_ROUTE_TABLE_ID" \
  --destination-cidr-block 0.0.0.0/0 \
  --gateway-id "$IGW_ID"
```

If an incorrect default route already exists, replace it:

```bash
aws ec2 replace-route \
  --region "$AWS_REGION" \
  --route-table-id "$PUBLIC_ROUTE_TABLE_ID" \
  --destination-cidr-block 0.0.0.0/0 \
  --gateway-id "$IGW_ID"
```

If the instance has no public IPv4, associate an Elastic IP for the lab or relaunch it with public IPv4 enabled in the public subnet. A private IP alone is not directly reachable from the internet.

## 8.5 Verification

```bash
aws ec2 describe-route-tables \
  --region "$AWS_REGION" \
  --route-table-ids "$PUBLIC_ROUTE_TABLE_ID" \
  --query 'RouteTables[0].Routes' \
  --output table

nc -zvw5 "$BASTION_PUBLIC_IP" 22

ssh -o ConnectTimeout=10 \
  -i ~/.ssh/REPLACE_KEY.pem \
  ec2-user@"$BASTION_PUBLIC_IP" \
  'hostname; uptime; sudo systemctl is-active sshd'
```

### Record actual evidence

```text
Before error:
[PASTE ACTUAL TIMEOUT]

Root cause evidence:
[PASTE ROUTE TABLE OUTPUT]

Change made:
[PASTE AWS CLI RESPONSE OR CONSOLE CHANGE]

After result:
[PASTE SUCCESSFUL SSH OR OPEN PORT RESULT]
```

Full standalone documentation: [`scenario-1-solution.md`](scenario-1-solution.md).

---

# 9. Scenario 2 - Website Not Loading Publicly

## 9.1 Symptom

- SSH succeeds, normally through the bastion.
- Nginx or Apache is running.
- `curl http://localhost:80` succeeds on the web instance.
- Public `curl http://WEB_PUBLIC_IP` times out or fails.

## 9.2 Selected root cause

The web EC2 instance has `sg-app-tier` attached instead of `sg-web-tier`.

This matches every symptom:

- `sg-app-tier` permits SSH from `sg-bastion`, so administration still works.
- The web service works locally because local loopback traffic does not require an inbound public security-group rule.
- `sg-app-tier` does not permit public TCP 80/443, so internet access fails.

## 9.3 Diagnosis

### Confirm service and listener on the instance

```bash
sudo systemctl status nginx --no-pager || \
sudo systemctl status httpd --no-pager

curl -v --connect-timeout 5 http://127.0.0.1:80/

sudo ss -lntp | grep -E '(:80|:443)\b'
```

The expected listener is normally:

```text
0.0.0.0:80
```

If it is bound only to `127.0.0.1:80`, update the web-server listen configuration and restart the service.

### Identify the attached security group

```bash
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$WEB_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{
    SubnetId:SubnetId,
    PublicIp:PublicIpAddress,
    PrivateIp:PrivateIpAddress,
    SecurityGroups:SecurityGroups
  }' \
  --output json
```

Broken result:

```text
Attached: sg-app-tier
Expected: sg-web-tier
```

Compare both groups:

```bash
aws ec2 describe-security-groups \
  --region "$AWS_REGION" \
  --group-ids "$APP_SG_ID" "$WEB_SG_ID" \
  --query 'SecurityGroups[].{
    GroupId:GroupId,
    GroupName:GroupName,
    Ingress:IpPermissions
  }' \
  --output json
```

Expected `sg-web-tier` rules:

```text
TCP 80  from 0.0.0.0/0
TCP 443 from 0.0.0.0/0
TCP 22  from sg-bastion
```

### Validate public-network prerequisites

Even after attaching the correct security group, confirm:

```bash
aws ec2 describe-subnets \
  --region "$AWS_REGION" \
  --subnet-ids "$PUBLIC_SUBNET_ID" \
  --query 'Subnets[0].{
    SubnetId:SubnetId,
    VpcId:VpcId,
    Cidr:CidrBlock,
    MapPublicIpOnLaunch:MapPublicIpOnLaunch
  }' \
  --output json

aws ec2 describe-route-tables \
  --region "$AWS_REGION" \
  --filters "Name=association.subnet-id,Values=$PUBLIC_SUBNET_ID" \
  --query 'RouteTables[].Routes' \
  --output table
```

If the web instance is actually in M2.08's private `10.0.2.0/24` subnet and has no public address, a public inbound SG rule is insufficient. For the direct-public lab design, launch a replacement web EC2 in the public subnet and attach `sg-web-tier`. In a production architecture, keep the web/application instances private and place a public load balancer in front of them.

## 9.4 Fix

Replace the incorrect group association with the intended web-tier group:

```bash
aws ec2 modify-instance-attribute \
  --region "$AWS_REGION" \
  --instance-id "$WEB_INSTANCE_ID" \
  --groups "$WEB_SG_ID"
```

If the instance legitimately needs more than one group, include every intended group in the command because `--groups` sets the complete group list for the primary network interface:

```bash
aws ec2 modify-instance-attribute \
  --region "$AWS_REGION" \
  --instance-id "$WEB_INSTANCE_ID" \
  --groups "$WEB_SG_ID" sg-OTHER_REQUIRED_GROUP
```

Confirm the web group itself contains port 80. Add the rule only if it is missing:

```bash
aws ec2 authorize-security-group-ingress \
  --region "$AWS_REGION" \
  --group-id "$WEB_SG_ID" \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0
```

Do not add duplicate rules. HTTPS should be opened only when TLS is configured:

```bash
aws ec2 authorize-security-group-ingress \
  --region "$AWS_REGION" \
  --group-id "$WEB_SG_ID" \
  --protocol tcp \
  --port 443 \
  --cidr 0.0.0.0/0
```

## 9.5 Verification

On the instance:

```bash
curl -fsS http://127.0.0.1:80/
sudo ss -lntp | grep ':80'
```

From the administrator workstation:

```bash
nc -zvw5 "$WEB_PUBLIC_IP" 80
curl -v --connect-timeout 10 "http://$WEB_PUBLIC_IP/"
```

Confirm the attached group:

```bash
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$WEB_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].SecurityGroups' \
  --output table
```

Check logs:

```bash
sudo tail -n 50 /var/log/nginx/access.log 2>/dev/null || true
sudo tail -n 50 /var/log/nginx/error.log 2>/dev/null || true

aws logs tail /cloudbootcamp/m209/nginx-access \
  --region "$AWS_REGION" \
  --since 10m
```

### Record actual evidence

```text
Local curl result:
[PASTE ACTUAL OUTPUT]

Incorrect attached SG:
[PASTE ACTUAL OUTPUT]

Change made:
[PASTE ACTUAL OUTPUT]

Public curl after fix:
[PASTE ACTUAL OUTPUT]
```

Full standalone documentation: [`scenario-2-solution.md`](scenario-2-solution.md).

---

# 10. Scenario 3 - Application Crashes After 30 Seconds

## 10.1 Symptom

- Node.js service starts.
- It retries a dependency connection.
- It exits after approximately 30 seconds.
- Error: `Cannot connect to database`.

## 10.2 Selected root cause

The `sg-database` inbound rule for TCP 3306 from `sg-app-tier` is missing or references the wrong source security group.

The application can start because its local code is valid, but it exits when the database connection retry period expires.

## 10.3 Collect application evidence

```bash
sudo systemctl status cloudbootcamp-app --no-pager
sudo journalctl -u cloudbootcamp-app --since '-10 minutes' --no-pager
sudo journalctl -u cloudbootcamp-app -n 100 --no-pager

sudo tail -n 100 /var/log/cloudbootcamp/app.log 2>/dev/null || true

aws logs tail /cloudbootcamp/m209/application \
  --region "$AWS_REGION" \
  --since 15m
```

Interpret the error accurately:

| Error pattern                       | Likely meaning                                                     |
| ----------------------------------- | ------------------------------------------------------------------ |
| `ETIMEDOUT` or connection timeout | SG, NACL, route, wrong IP, or dropped traffic                      |
| `ECONNREFUSED`                    | Host reachable, but MySQL not listening on the target address/port |
| `Access denied for user`          | Network works; credentials or MySQL grants are wrong               |
| `ENOTFOUND`                       | Invalid database hostname or DNS issue                             |

## 10.4 Check application configuration

Do not print passwords into screenshots or commit them to GitHub.

```bash
sudo systemctl cat cloudbootcamp-app
sudo systemctl show cloudbootcamp-app \
  --property=Environment \
  --no-pager

getent hosts "$DB_PRIVATE_IP" || true
nc -zvw5 "$DB_PRIVATE_IP" 3306
```

Expected configuration:

```text
DB_HOST=<database private IP or private DNS>
DB_PORT=3306
```

Do not point the application to the database's public address when both instances are in the same VPC.

## 10.5 Verify both instances have the correct security groups

Application instance:

```bash
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$APP_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{
    PrivateIp:PrivateIpAddress,
    SecurityGroups:SecurityGroups
  }' \
  --output json
```

The application EC2 must have `$APP_SG_ID` attached.

Database instance:

```bash
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --instance-ids "$DB_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{
    State:State.Name,
    PrivateIp:PrivateIpAddress,
    SubnetId:SubnetId,
    SecurityGroups:SecurityGroups
  }' \
  --output json
```

Database ingress:

```bash
aws ec2 describe-security-groups \
  --region "$AWS_REGION" \
  --group-ids "$DB_SG_ID" \
  --query 'SecurityGroups[0].IpPermissions' \
  --output json
```

Broken state:

```text
No TCP 3306 rule from sg-app-tier
```

Required state:

```text
Protocol: TCP
Port: 3306
Source: sg-app-tier
```

## 10.6 Fix the database security group

Create a JSON permission file:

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
```

Apply the rule:

```bash
aws ec2 authorize-security-group-ingress \
  --region "$AWS_REGION" \
  --group-id "$DB_SG_ID" \
  --ip-permissions file:///tmp/db-mysql-ingress.json
```

Do **not** use this insecure rule:

```text
TCP 3306 from 0.0.0.0/0
```

## 10.7 Verify MySQL on the database host

Connect through the bastion or the approved administration path, then run:

```bash
sudo systemctl status mysqld --no-pager || \
sudo systemctl status mariadb --no-pager

sudo ss -lntp | grep ':3306'

sudo journalctl -u mysqld -n 100 --no-pager 2>/dev/null || \
sudo journalctl -u mariadb -n 100 --no-pager
```

Expected listener:

```text
0.0.0.0:3306
```

or the database instance's private address. If MySQL listens only on `127.0.0.1:3306`, update `bind-address` to the private interface or `0.0.0.0`, then restart MySQL. Security-group restrictions remain mandatory.

## 10.8 Restart and verify the application

```bash
nc -zvw5 "$DB_PRIVATE_IP" 3306

sudo systemctl restart cloudbootcamp-app
sleep 35
sudo systemctl is-active cloudbootcamp-app
sudo systemctl status cloudbootcamp-app --no-pager
sudo journalctl -u cloudbootcamp-app --since '-2 minutes' --no-pager
```

Test the service locally and through the web tier as applicable:

```bash
curl -v --connect-timeout 5 http://127.0.0.1:8080/health
```

Expected result:

```text
Application remains active for longer than 30 seconds.
Database connection succeeds.
Health endpoint returns HTTP 200.
```

### Record actual evidence

```text
Application error before fix:
[PASTE ACTUAL JOURNAL OR CLOUDWATCH OUTPUT]

Missing/wrong database SG rule:
[PASTE ACTUAL OUTPUT]

Change made:
[PASTE ACTUAL OUTPUT]

Application status and health after 35+ seconds:
[PASTE ACTUAL OUTPUT]
```

Full standalone documentation: [`scenario-3-solution.md`](scenario-3-solution.md).

---

## 11. Implementation Log

Complete this table during execution:

| Date/time            | Scenario | Before state         | Diagnostic evidence   | Change                      | Verification              | Rollback                               |
| -------------------- | -------- | -------------------- | --------------------- | --------------------------- | ------------------------- | -------------------------------------- |
| `YYYY-MM-DD HH:MM` | 1        | SSH timed out        | Missing default route | Restored IGW route          | SSH succeeded             | Delete/restore prior route only in lab |
| `YYYY-MM-DD HH:MM` | 2        | Public HTTP failed   | Wrong SG attached     | Attached`sg-web-tier`     | HTTP 200 from workstation | Reattach original SG if needed         |
| `YYYY-MM-DD HH:MM` | 3        | App exited after 30s | DB 3306 rule absent   | Added source`sg-app-tier` | App active and health 200 | Revoke exact test rule                 |

Do not enter a successful result until the corresponding command and screenshot have been captured.

---

## 12. Before-and-After Screenshot Checklist

```text
screenshots/
├── 
```

See [`screenshots/README.md`](screenshots/README.md) for the evidence expected in each file.

---

## 13. Final Results Summary

Complete after execution:

| Scenario            | Root cause confirmed? | Fix implemented? | Verification                               |
| ------------------- | --------------------- | ---------------- | ------------------------------------------ |
| SSH timeout         | `[Yes/No]`          | `[Yes/No]`     | `[Successful SSH / TCP 22 test]`         |
| Website not loading | `[Yes/No]`          | `[Yes/No]`     | `[HTTP status and screenshot]`           |
| Application crash   | `[Yes/No]`          | `[Yes/No]`     | `[Active after 35 seconds and HTTP 200]` |

### Learning objectives

- [X] A systematic troubleshooting workflow is documented.
- [X] EC2, VPC, route-table, SG, NACL, port, process, and service commands are provided.
- [X] CloudWatch Logs installation and query procedures are included.
- [X] Three architecture-specific root causes and fixes are documented.
- [ ] Replace placeholders with actual AWS evidence.
- [ ] Add before-and-after screenshots.
- [ ] Confirm all three fixes in the AWS account.

---

## 14. Cleanup and Security Review

After grading evidence is collected:

1. Remove temporary test resources that are no longer required.
2. Confirm SSH remains restricted to the current administrator `/32` address.
3. Confirm MySQL 3306 is allowed only from `sg-app-tier`.
4. Remove any temporary `0.0.0.0/0` rule that was added during testing.
5. Release unused Elastic IPs.
6. Stop or terminate temporary EC2 instances.
7. Delete unused log groups only when their evidence is no longer required.
8. Never commit private keys, database passwords, access keys, or unredacted secrets.

List project instances before cleanup:

```bash
aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --filters \
    "Name=tag:Project,Values=CloudBootcamp" \
    "Name=tag:Lab,Values=M2.09" \
    "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query 'Reservations[].Instances[].[InstanceId,State.Name,InstanceType,PublicIpAddress]' \
  --output table
```

---

## 15. References

- [M2.08 architecture documentation](https://github.com/HafizAQ/ce-lab-architecture-documentation/blob/main/ARCHITECTURE.md)
- [M2.08 security matrix](https://github.com/HafizAQ/ce-lab-architecture-documentation/blob/main/SECURITY.md)
- [M2.09 lab repository](https://github.com/cloud-engineering-bootcamp/ce-lab-troubleshooting-debug)
- [AWS: Enable internet access using an Internet Gateway](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Internet_Gateway.html)
- [AWS: Route to an Internet Gateway](https://docs.aws.amazon.com/vpc/latest/userguide/route-table-options.html)
- [AWS: Security-group rules and group references](https://docs.aws.amazon.com/vpc/latest/userguide/security-group-rules.html)
- [AWS: Security groups for EC2](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-security-groups.html)
- [AWS: Install the CloudWatch agent](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/Install-CloudWatch-Agent.html)
- [AWS: Getting started with CloudWatch Logs](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/CWL_GettingStarted.html)
