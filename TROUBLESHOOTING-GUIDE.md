# Troubleshooting Guide

## Methodology

To systematically troubleshoot cloud deployment issues, I follow a layered approach:

### 1. Verify Infrastructure State

* Check instance status using AWS CLI
* Confirm instance is running and healthy

### 2. Validate Network Configuration

* Inspect security groups (inbound/outbound rules)
* Check route tables and internet gateway access
* Confirm subnet type (public vs private)

### 3. Test Connectivity

* Use tools like:

  * `nc` (netcat)
  * `telnet`
  * `curl`
* Identify whether traffic reaches the instance

### 4. Inspect Application State

* Verify application process is running
* Check listening ports (`ss -tuln`)
* Confirm binding address (0.0.0.0 vs 127.0.0.1)

### 5. Analyze Logs

* System logs: `/var/log/messages`
* Service logs: `journalctl`
* Cloud logs via Amazon CloudWatch

### 6. Identify Root Cause

* Distinguish between:

  * Network issues
  * Configuration errors
  * Application bugs

### 7. Apply Fix and Validate

* Implement minimal fix
* Re-test connectivity and functionality
* Ensure persistence (e.g., config files updated)

---

## Key Principles

* Start from outside (network) and move inward (application)
* Test one assumption at a time
* Use logs to confirm hypotheses
* Document findings clearly

