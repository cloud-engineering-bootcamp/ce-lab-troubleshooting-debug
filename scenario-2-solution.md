# Scenario 2: Website Not Loading

## Problem Description

Apache was running on the instance and responded fine on localhost, but the website was completely unreachable from the public internet.

## Initial Symptoms

```bash
# From local machine:
curl 3.124.205.22
# curl: (7) Failed to connect to 3.124.205.22 port 80 after 15584 ms: Could not connect to server

nc -zv 3.124.205.22 80
# nc: connectx to 3.124.205.22 port 80 (tcp) failed: Network is down
```

## Investigation

### Step 1 – Verify Apache is Running (SSH in First)

Thanks to the fix in Scenario 1, we could SSH into the instance. Inside, Apache was confirmed active:

```bash
sudo systemctl status httpd
# ● httpd.service - The Apache HTTP Server
#      Active: active (running) since Mon 2026-05-04 07:35:17 UTC
#      ...
#      httpd[3864]: Server configured, listening on: port 80
```

Local curl also worked fine:

```bash
curl 172.31.45.236
# Hello World
```

![Apache running and responding locally](screenshots/scenario2-testing.png)

### Step 2 – Inspect the Security Group

The security group `sg-0790d3d7313f8fc5b` was missing an **HTTP inbound rule on port 80**. Only SSH (port 22) was listed.

![Security group missing HTTP rule](screenshots/scenario2-problem.png)

The application was healthy. The problem was purely at the firewall layer — no traffic on port 80 was being allowed from the internet.

## Root Cause

The EC2 security group had no inbound rule permitting HTTP traffic (port 80) from the public internet (`0.0.0.0/0`). Apache was running and listening, but the security group silently dropped all external traffic before it reached the instance.

## Fix Applied

Added an HTTP inbound rule to the security group:
- **Type:** HTTP
- **Protocol:** TCP
- **Port:** 80
- **Source:** `0.0.0.0/0` (anywhere)

Also added HTTPS (port 443) for completeness.

![Adding HTTP and HTTPS inbound rules](screenshots/scenario2-fixing.png)

## Verification

After saving the updated rules, the website became publicly accessible:

```bash
curl 3.124.205.22
# Hello World
```

![Website loading successfully from public internet](screenshots/scenario2-testing.png)

## Summary

| Field | Value |
|-------|-------|
| **Instance ID** | `i-00bfb911860fdba4e` |
| **Security Group** | `sg-0790d3d7313f8fc5b` (launch-wizard-4) |
| **Root Cause** | Missing HTTP (port 80) inbound rule in security group |
| **Fix** | Added HTTP `0.0.0.0/0` inbound rule (+ HTTPS `0.0.0.0/0`) |
