# Scenario 1: Can't SSH to Instance

## Problem Description

The EC2 instance was running but all SSH connection attempts timed out.

## Initial Symptoms

```bash
ssh -i my-second-key.pem ec2-user@3.124.205.22
# ssh: connect to host 3.124.205.22 port 22: Operation timed out

ssh -i my-third-key.pem ec2-user@3.124.205.22
# ssh: connect to host 3.124.205.22 port 22: Operation timed out
```

## Investigation

### Step 1 – Verify the Instance is Running

Checked the AWS Console. The instance `i-00bfb911860fdba4e` was confirmed **Running** with public IP `3.124.205.22`.

![Instance configuration showing Running state](screenshots/scenario1-intance-configuration.png)

### Step 2 – Examine the Security Group

The security group `sg-0790d3d7313f8fc5b (launch-wizard-4)` had an SSH rule restricted to a **specific IP address (`91.11.67.2/32`)**.

![Security group with wrong source IP for SSH](screenshots/scenario1-investigating-wrongip.png)

The rule was pointing to `91.11.67.2/32`, but my actual public IP was **`91.11.68.2`** — one octet off. This meant the firewall was silently blocking all SSH connections from my machine.

## Root Cause

The security group inbound rule for port 22 (SSH) had an **incorrect source IP address** (`91.11.67.2/32` instead of `91.11.68.2/32`). TCP connections were timing out because no traffic was being allowed through.

## Fix Applied

Updated the SSH inbound rule in the security group to use the correct source IP: `91.11.68.2/32`.

![Fixing the SSH rule with correct IP](screenshots/scenario1-fixing.png)

## Verification

After saving the updated rule, SSH connection succeeded immediately:

```bash
ssh -i my-third-key.pem ec2-user@3.124.205.22
# The authenticity of host '3.124.205.22 (3.124.205.22)' can't be established.
# ED25519 key fingerprint is SHA256:u20uREmQADJ/2+8cB+qS/+jz39Y/5MDx1rTcnbbiHxE.
# Are you sure you want to continue connecting (yes/no/[fingerprint])? yes
# Warning: Permanently added '3.124.205.22' (ED25519) to the list of known hosts.
#    ,     #_
#    ~\_  ####_        Amazon Linux 2023
#   ~~  \_#####\
# ...
# [ec2-user@ip-172-31-45-236 ~]$
```

## Summary

| Field | Value |
|-------|-------|
| **Instance ID** | `i-00bfb911860fdba4e` |
| **Security Group** | `sg-0790d3d7313f8fc5b` (launch-wizard-4) |
| **Root Cause** | Wrong source IP in SSH inbound rule |
| **Fix** | Changed source from `91.11.67.2/32` → `91.11.68.2/32` |
