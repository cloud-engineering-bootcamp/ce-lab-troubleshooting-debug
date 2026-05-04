# Scenario 3: Application Crashes – Cannot Connect to Database

## Problem Description

The application started successfully but crashed after ~30 seconds with the error: **"Cannot connect to database"**.

## Initial Symptoms

The app would launch, run briefly, then terminate with a database connectivity error. The RDS instance `database-troubleshooting` was running and appeared healthy in the AWS Console.

![Application crash showing database connection error](screenshots/scenario3-problem.png)

## Investigation

### Step 1 – Test Database Connectivity from the EC2 Instance

SSHed into the instance and tested TCP connectivity to the RDS endpoint on port 3306:

```bash
sudo nc -zv database-troubleshooting.czs4k6iwsqhx.eu-central-1.rds.amazonaws.com 3306
# Ncat: Version 7.93
# Ncat: TIMEOUT.
```

The connection timed out — the EC2 instance could not reach the database. This confirmed a **network/firewall problem**, not a credentials or application bug.

### Step 2 – Inspect the RDS Security Group

Navigated to the RDS instance's security group `sg-018b25ffeed14558d (db-troubleshooting)` in the AWS Console.

**Finding:** The security group had **zero inbound rules**.

![RDS security group with no inbound rules](screenshots/scenario3-problem.png)

No traffic was being allowed into the database on any port — not even from within the same VPC.

### Step 3 – Review the RDS Configuration

Checked the RDS connectivity & security settings for the correct endpoint, port, and VPC.

![RDS database configuration and connectivity details](screenshots/scenario3-db-configuration.png)

The RDS instance was in the same VPC (`vpc-0eeea26d366acd499`) as the EC2 instance, so the fix only needed to allow the EC2 security group as a source.

## Root Cause

The RDS instance's security group (`db-troubleshooting`) had **no inbound rules**, completely blocking all traffic to port 3306. The EC2 instance had no path to reach the database.

## Fix Applied

**Option A – Manual fix** (added directly to the RDS security group):

Added an inbound rule to `sg-018b25ffeed14558d`:
- **Type:** MYSQL/Aurora
- **Protocol:** TCP
- **Port:** 3306
- **Source:** `sg-018b25ffeed14558d` (the EC2 instance's security group)

![Adding MySQL inbound rule to RDS security group](screenshots/scenario3-fixing.png)

**Option B – AWS RDS "Set up EC2 connection" wizard** (also used for full setup):

Used the RDS console's built-in connection wizard to automatically create the security group pair `rds-ec2-3` and `ec2-rds-3`, which wires up the EC2↔RDS traffic correctly.

![AWS RDS connection wizard review screen](screenshots/scenario3-fixing2.png)

## Verification

After applying the fix, the TCP connection to port 3306 succeeded:

```bash
sudo nc -zv database-troubleshooting.czs4k6iwsqhx.eu-central-1.rds.amazonaws.com 3306
# Ncat: Version 7.93
# Ncat: Connected to 172.31.48.119:3306.
# Ncat: 0 bytes sent, 0 bytes received in 0.02 seconds.
```

![Successful database connection after fix](screenshots/_scenario3-testing.png)

The application no longer crashed and maintained its connection to the database.

## Summary

| Field | Value |
|-------|-------|
| **RDS Instance** | `database-troubleshooting` |
| **RDS Security Group** | `sg-018b25ffeed14558d` (db-troubleshooting) |
| **Root Cause** | RDS security group had no inbound rules — port 3306 completely blocked |
| **Fix** | Added MYSQL/Aurora inbound rule sourced from the EC2 security group |
| **Verification** | `nc -zv` to port 3306 returned `Connected` |
