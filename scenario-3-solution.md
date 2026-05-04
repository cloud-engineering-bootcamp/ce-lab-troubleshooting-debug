# Scenario 3: Application Crashes

## Problem

* Application starts successfully
* Crashes after ~30 seconds
* Error: "Cannot connect to database"

---

## Investigation

### Step 1: Check Logs

```bash
journalctl -u myapp -n 50
```

Result:

```
ERROR: timeout connecting to database at db.internal:5432
```

---

### Step 2: Check Process

```bash
ps aux | grep myapp
```

Result: Application repeatedly restarts

---

### Step 3: Test Database Connectivity

```bash
nc -zv db.internal 5432
```

Result: Timeout

---

### Step 4: Check Database Security Group

```bash
aws ec2 describe-security-groups --group-ids sg-db
```

Result:

* DB allows traffic only from different subnet

---

## Root Cause

Database security group does not allow inbound traffic from the application instance.

---

## Solution

Update DB security group:

```
Allow port 5432 from application security group
```

---

## Validation

```bash
nc -zv db.internal 5432
```

Result: Connection successful

Application remains stable after restart.

---

## Summary

Crash was caused by blocked database connectivity due to incorrect security group rules.

