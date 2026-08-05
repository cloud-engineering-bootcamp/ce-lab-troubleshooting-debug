# AWS Troubleshooting Guide

## Purpose

This guide provides a repeatable method for troubleshooting EC2 connectivity, public web access, application services, and database dependencies. It is based on the M2.08 flow:

```text
Internet -> Web:80/443 -> Application:8080 -> Database:3306
Administrator -> Bastion:22 -> Private tiers:22
```

## Core Rules

1. Reproduce the problem before changing anything.
2. Capture the exact error and timestamp.
3. Establish the expected traffic path.
4. Start with resource state, then move through network and application layers.
5. Change one variable at a time.
6. Verify from the original source, not only from the server itself.
7. Record a rollback action for every configuration change.
8. Never weaken security controls permanently to make a test pass.

## Seven-Step Method

### 1. Define

Write a one-sentence problem statement:

```text
From <source>, connection to <destination>:<port> produces <exact result>, but <expected result> is required.
```

Example:

```text
From my current public IPv4, TCP 22 to the bastion public IP times out, although the instance is running and sg-bastion permits my /32 address.
```

### 2. Scope

Determine whether the issue affects:

- One client or all clients
- One instance or an entire subnet
- One port or all ports
- One service or the whole operating system
- One Availability Zone or all zones
- Only new deployments or previously working resources

### 3. Baseline

Capture before-state evidence:

```bash
aws ec2 describe-instances --instance-ids i-REPLACE_ME
aws ec2 describe-instance-status --instance-ids i-REPLACE_ME --include-all-instances
aws ec2 describe-security-groups --group-ids sg-REPLACE_ME
```

Record tags, VPC, subnet, private/public IP, attached SGs, route table, NACL, and system status.

### 4. Trace the Path

Use this order:

| Layer | Question | Evidence |
|---|---|---|
| EC2 | Is the instance running and healthy? | State and status checks |
| Addressing | Is the client using the correct IP/DNS? | ENI, public/private IP |
| Routing | Can packets reach and return? | Route table, IGW/NAT |
| Filtering | Is the port allowed? | SG and NACL |
| Host | Is a firewall dropping traffic? | `nft`, `iptables`, `firewall-cmd` |
| Socket | Is a process listening? | `ss -lntp` |
| Service | Is systemd reporting errors? | `systemctl`, `journalctl` |
| Application | Are dependencies/configuration correct? | Application logs, env vars |

### 5. Isolate

Use tests that reduce uncertainty:

```bash
# External path
nc -zvw5 HOST PORT
curl -v --connect-timeout 10 URL

# Local listener
curl -v http://127.0.0.1:80
ss -lntp

# Dependency path
nc -zvw5 DB_PRIVATE_IP 3306
getent hosts DB_HOSTNAME
```

Interpret common results:

| Result | Interpretation |
|---|---|
| Timeout | Packet dropped, no route, wrong address, ACL, SG, or return-path issue |
| Connection refused | Destination reached but no process listening on the port |
| Permission denied in SSH | Network works; investigate key, username, file permissions, or `authorized_keys` |
| HTTP 502/504 | Front end reachable; upstream application is failing or unavailable |
| HTTP 403 | Web service reachable; access/configuration issue |
| DB access denied | Database reachable; investigate credentials and grants |
| DNS not found | Incorrect name or DNS/resolver problem |

### 6. Correct and Verify

Before the change:

```text
Hypothesis:
Evidence:
Expected effect:
Rollback:
```

After the change:

- Repeat the failed command.
- Confirm service state.
- Check recent logs.
- Wait beyond the original failure window.
- Test from the original client.
- Confirm no unintended port was opened.

### 7. Document

Use this record:

```markdown
## Incident Record
- Date/time:
- Symptom:
- Expected behavior:
- Scope:
- Root cause:
- Evidence:
- Change:
- Verification:
- Rollback:
- Prevention:
```

## AWS Network Checklist

### Public EC2 prerequisite

A directly internet-reachable IPv4 EC2 instance normally requires all of the following:

- Running instance and healthy status checks
- Public IPv4 or Elastic IP
- Subnet route `0.0.0.0/0 -> Internet Gateway`
- Internet Gateway attached to the VPC
- Security group permitting the destination port
- Network ACL permitting request and return traffic
- Service listening on the expected address/port

### Private tier prerequisite

For application-to-database traffic inside one VPC:

- Use the database private IP/private DNS.
- Ensure local VPC routing exists.
- Attach `sg-app-tier` to the application.
- Permit 3306 on `sg-database` from `sg-app-tier`.
- Verify MySQL is listening on the private interface.
- Verify database credentials and grants after the network test succeeds.

## Host Commands

```bash
# Processes and sockets
ps auxf
sudo ss -lntp
sudo ss -s

# Services
sudo systemctl --failed
sudo systemctl status SERVICE --no-pager
sudo journalctl -u SERVICE -n 100 --no-pager
sudo journalctl -u SERVICE --since '-10 minutes' --no-pager

# Linux logs
sudo tail -n 100 /var/log/messages
sudo tail -n 100 /var/log/secure
sudo dmesg --level=err,warn | tail -n 50

# DNS and routes
getent hosts HOSTNAME
ip address
ip route
resolvectl status 2>/dev/null || cat /etc/resolv.conf

# Local HTTP
curl -v http://127.0.0.1:80
curl -v http://127.0.0.1:8080/health
```

## CloudWatch Logs Workflow

1. Attach an EC2 instance role with CloudWatch agent permissions.
2. Install the unified CloudWatch agent.
3. Collect system, web-server, and application logs.
4. Reproduce the error and note its timestamp.
5. Query only the relevant time window.
6. Correlate application errors with configuration changes.
7. Save a screenshot showing the log group, stream, timestamp, and error.

Example:

```bash
aws logs tail /cloudbootcamp/m209/application --since 15m
aws logs tail /cloudbootcamp/m209/application --since 5m --follow
```

## Security Guardrails

- Do not open SSH to `0.0.0.0/0` as a permanent fix.
- Do not open MySQL 3306 to the internet.
- Prefer SG-to-SG rules for application tiers.
- Do not commit `.pem` files, access keys, database passwords, or environment files.
- Use a dedicated lab route table when intentionally reproducing a routing fault.
- Restore every intentionally broken rule immediately after evidence is captured.
