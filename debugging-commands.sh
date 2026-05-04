#!/bin/bash
# ============================================================
#  Cloud Engineering – Troubleshooting Command Reference
#  Usage: reference script – not meant to be run end-to-end
# ============================================================

# ── Variables (set these before running individual commands) ──
INSTANCE_ID="i-xxxxx"
SG_ID="sg-xxxxx"
PUBLIC_IP="x.x.x.x"
PRIVATE_IP="172.x.x.x"
KEY_FILE="my-key.pem"
EC2_USER="ec2-user"
RDS_ENDPOINT="your-db.xxxxxx.eu-central-1.rds.amazonaws.com"
DB_PORT=3306
HTTP_PORT=80


# ──────────────────────────────────────────────────────────────
#  1. INSTANCE DIAGNOSTICS
# ──────────────────────────────────────────────────────────────

# Describe instance state, type, IP addresses, SGs
aws ec2 describe-instances --instance-ids "$INSTANCE_ID"

# Check instance system and instance health status
aws ec2 describe-instance-status --instance-ids "$INSTANCE_ID"

# Get just the public IP of an instance
aws ec2 describe-instances \
  --instance-ids "$INSTANCE_ID" \
  --query "Reservations[0].Instances[0].PublicIpAddress" \
  --output text


# ──────────────────────────────────────────────────────────────
#  2. SECURITY GROUP INSPECTION
# ──────────────────────────────────────────────────────────────

# Full security group details (inbound + outbound rules)
aws ec2 describe-security-groups --group-ids "$SG_ID"

# List only inbound rules
aws ec2 describe-security-groups \
  --group-ids "$SG_ID" \
  --query "SecurityGroups[0].IpPermissions"

# Find your current public IP (to check against SG rules)
curl -s https://checkip.amazonaws.com


# ──────────────────────────────────────────────────────────────
#  3. NETWORK CONNECTIVITY TESTING (from local machine)
# ──────────────────────────────────────────────────────────────

# Test TCP port reachability (SSH)
nc -zv "$PUBLIC_IP" 22

# Test TCP port reachability (HTTP)
nc -zv "$PUBLIC_IP" "$HTTP_PORT"

# HTTP request with full verbose output
curl -v "http://$PUBLIC_IP"

# Test with timeout
curl --connect-timeout 5 "http://$PUBLIC_IP"


# ──────────────────────────────────────────────────────────────
#  4. SSH ACCESS
# ──────────────────────────────────────────────────────────────

# Standard SSH login
ssh -i "$KEY_FILE" "$EC2_USER@$PUBLIC_IP"

# SSH with verbose output (useful for debugging key issues)
ssh -v -i "$KEY_FILE" "$EC2_USER@$PUBLIC_IP"

# Fix key permissions if needed
chmod 400 "$KEY_FILE"


# ──────────────────────────────────────────────────────────────
#  5. ON-INSTANCE DIAGNOSTICS (run after SSH-ing in)
# ──────────────────────────────────────────────────────────────

# Check Apache / httpd status
sudo systemctl status httpd

# Start / restart Apache
sudo systemctl start httpd
sudo systemctl restart httpd

# Check all listening ports
ss -tuln

# Check if a specific port is being listened on
ss -tuln | grep ":80"

# Test local HTTP response
curl http://localhost
curl "http://$PRIVATE_IP"

# View running processes
ps aux | grep httpd

# Live system log (Ctrl+C to stop)
sudo tail -f /var/log/messages

# Last 50 log lines for Apache
sudo journalctl -u httpd -n 50

# Check Apache error log directly
sudo tail -f /var/log/httpd/error_log


# ──────────────────────────────────────────────────────────────
#  6. DATABASE CONNECTIVITY (run from EC2 instance)
# ──────────────────────────────────────────────────────────────

# Test TCP connectivity to RDS
sudo nc -zv "$RDS_ENDPOINT" "$DB_PORT"

# Alternative with timeout
sudo nc -zv -w 5 "$RDS_ENDPOINT" "$DB_PORT"

# DNS resolution check
nslookup "$RDS_ENDPOINT"
dig "$RDS_ENDPOINT"

# MySQL client connection test (if mysql client installed)
# mysql -h "$RDS_ENDPOINT" -P "$DB_PORT" -u <username> -p


# ──────────────────────────────────────────────────────────────
#  7. RDS INSPECTION (from local machine / CloudShell)
# ──────────────────────────────────────────────────────────────

# Describe all RDS instances
aws rds describe-db-instances

# Describe a specific RDS instance
aws rds describe-db-instances --db-instance-identifier "database-troubleshooting"

# Get RDS endpoint
aws rds describe-db-instances \
  --db-instance-identifier "database-troubleshooting" \
  --query "DBInstances[0].Endpoint.Address" \
  --output text
