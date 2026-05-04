# Scenario 2: Website Not Loading

## Problem

* SSH works
* Application runs successfully
* `curl localhost` works
* Public access fails

---

## Investigation

### Step 1: Check Listening Address

```bash
ss -tuln | grep 3000
```

Result:

```
127.0.0.1:3000
```

---

### Step 2: Check Security Group

```bash
aws ec2 describe-security-groups --group-ids sg-xxxxx
```

Result:

* Port 3000 not open

---

### Step 3: External Connectivity Test

```bash
nc -zv <public-ip> 3000
```

Result: Connection refused

---

## Root Cause

1. Application bound to localhost (127.0.0.1)
2. Port 3000 not allowed in security group

---

## Solution

### Fix 1: Bind Application to All Interfaces

```bash
node app.js --host 0.0.0.0
```

---

### Fix 2: Update Security Group

Add inbound rule:

```
Port: 3000
Source: 0.0.0.0/0 (or restricted IP)
```

---

## Validation

```bash
curl http://<public-ip>:3000
```

Result: Successful response

---

## Summary

The issue was caused by both application binding and missing firewall rules.

