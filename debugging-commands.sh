#!/bin/bash

# =========================

# INSTANCE DIAGNOSTICS

# =========================

aws ec2 describe-instances --instance-ids i-xxxxx
aws ec2 describe-instance-status --instance-ids i-xxxxx

# =========================

# SECURITY GROUPS

# =========================

aws ec2 describe-security-groups --group-ids sg-xxxxx

# =========================

# NETWORK TESTING

# =========================

nc -zv <instance-ip> 22
nc -zv <instance-ip> 3000
telnet <instance-ip> 22
curl -v http://<instance-ip>

# =========================

# ON INSTANCE CHECKS

# =========================

ps aux | grep app
systemctl status myapp
journalctl -u myapp -n 50
tail -f /var/log/messages

# =========================

# PORT CHECKING

# =========================

ss -tuln | grep 3000

# =========================

# DATABASE CONNECTIVITY

# =========================

nc -zv db.internal 5432

