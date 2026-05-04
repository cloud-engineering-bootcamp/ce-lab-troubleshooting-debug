# Scenario 1: Cannot SSH to Instance

## Problem

* EC2 instance is running
* Security group allows SSH (port 22)
* SSH connection times out

## Investigation

### Step 1: Check Instance Status

```bash
aws ec2 describe-instance-status --instance-ids i-xxxxx
```

Result: Instance is healthy

---

### Step 2: Verify Security Group

```bash
aws ec2 describe-security-groups --group-ids sg-xxxxx
```

Result: Port 22 open to correct IP

---

### Step 3: Test Connectivity

```bash
nc -zv <public-ip> 22
```

Result: Timeout

---

### Step 4: Check Route Table

```bash
aws ec2 describe-route-tables
```

## Root Cause

The instance was in a subnet without a route to an Internet Gateway.

---

## Solution

* Attach an Internet Gateway to the VPC
* Update route table:

  ```
  0.0.0.0/0 → igw-xxxxxx
  ```

---

## Validation

* Retested SSH:

  ```bash
  ssh ec2-user@<public-ip>
  ```
* Connection successful

---

## Summary

SSH failed due to missing internet routing, not security group misconfiguration.

