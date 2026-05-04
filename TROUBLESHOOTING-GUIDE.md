# Cloud Engineering Troubleshooting Guide

## Methodology

When debugging cloud infrastructure issues, follow this structured approach:

### 1. Define the Problem
- What is the expected behavior?
- What is the actual behavior?
- What error messages or symptoms are visible?
- When did it start? Was anything recently changed?

### 2. Gather Information (Outside → Inside)
Start from the broadest scope and narrow down:

```
Internet → Load Balancer → Security Group → Instance → OS → Application → Config
```

### 3. Layered Diagnosis Framework

| Layer | What to Check | Tools |
|-------|--------------|-------|
| **Network** | Reachability, routing, DNS | `ping`, `nc`, `traceroute` |
| **Firewall** | Security group rules, NACLs | AWS Console, `aws ec2 describe-security-groups` |
| **Instance** | State, health checks | `aws ec2 describe-instance-status` |
| **OS** | Services, ports, processes | `systemctl`, `ss`, `ps aux` |
| **Application** | Logs, config, dependencies | `journalctl`, `tail -f`, app-specific logs |

### 4. Isolate the Failure
Use divide-and-conquer:
- Can you reach the instance at all? (SSH)
- Can you reach the service from inside the instance? (`curl localhost`)
- Can you reach the service from outside? (`curl <public-ip>`)
- Can the service reach its dependencies? (`nc -zv <db-host> <port>`)

### 5. Fix and Verify
- Apply one change at a time
- Document what you changed and why
- Verify the fix actually resolves the issue
- Check for unintended side effects

---

## Common AWS Troubleshooting Patterns

### SSH Access Issues
1. Check instance is Running
2. Check security group allows port 22 from **your** IP
3. Verify you're using the correct key pair
4. Confirm you're connecting to the **correct public IP**
5. Check NACLs (if applicable)

### HTTP/HTTPS Access Issues
1. Confirm the application is running (`systemctl status`)
2. Confirm it responds locally (`curl localhost`)
3. Check security group allows port 80/443 from `0.0.0.0/0`
4. Check if an Elastic IP or correct public IP is being used

### Database Connectivity Issues
1. Verify the DB instance is available
2. Check the RDS security group allows inbound on port 3306 from the EC2 instance
3. Test connectivity: `nc -zv <rds-endpoint> 3306`
4. Check credentials and connection string in the application config

---

## Quick Reference Commands

```bash
# ── Instance Diagnostics ──────────────────────────────────────
aws ec2 describe-instances --instance-ids i-xxxxx
aws ec2 describe-instance-status --instance-ids i-xxxxx

# ── Security Group Inspection ─────────────────────────────────
aws ec2 describe-security-groups --group-ids sg-xxxxx

# ── Network Connectivity Testing ──────────────────────────────
nc -zv <host> <port>           # TCP port check
curl -v http://<ip>            # HTTP request with verbose output
telnet <ip> <port>             # Alternative TCP check

# ── On the Instance ───────────────────────────────────────────
ps aux | grep <process>        # Find running processes
systemctl status <service>     # Check service status
journalctl -u <service> -n 50  # Last 50 log lines for a service
tail -f /var/log/messages       # Live system log
ss -tuln | grep <port>         # Show listening ports
curl localhost:<port>           # Test local service
```

---

## Lessons Learned

| Issue | Root Cause | Fix |
|-------|-----------|-----|
| SSH timeout | Security group SSH rule pointed to wrong IP | Update SG rule to correct source IP |
| HTTP not reachable externally | SG missing port 80 inbound rule | Add HTTP inbound rule `0.0.0.0/0` |
| App crashes after start | RDS SG had no inbound rule from EC2 | Add MySQL/3306 rule sourced from EC2 SG |
