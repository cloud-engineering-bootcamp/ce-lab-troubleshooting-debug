# ce-lab-troubleshooting

Cloud Engineering Lab – AWS Troubleshooting Scenarios

## Contents

| File | Description |
|------|-------------|
| [`TROUBLESHOOTING-GUIDE.md`](TROUBLESHOOTING-GUIDE.md) | General methodology and approach |
| [`scenario-1-solution.md`](scenario-1-solution.md) | Fix for: Can't SSH to Instance |
| [`scenario-2-solution.md`](scenario-2-solution.md) | Fix for: Website Not Loading |
| [`scenario-3-solution.md`](scenario-3-solution.md) | Fix for: Application Crashes – DB Connection |
| [`debugging-commands.sh`](debugging-commands.sh) | Reusable diagnostic command reference |
| [`screenshots/`](screenshots/) | Before/after screenshots for all scenarios |

## Scenario Summaries

### Scenario 1 – Can't SSH to Instance
**Root cause:** Security group SSH rule had the wrong source IP (`91.11.67.2/32` instead of `91.11.68.2/32`).  
**Fix:** Updated the inbound rule to the correct IP.

### Scenario 2 – Website Not Loading
**Root cause:** Security group had no HTTP (port 80) inbound rule — Apache was running fine but all external traffic was blocked.  
**Fix:** Added HTTP `0.0.0.0/0` inbound rule to the security group.

### Scenario 3 – Application Crashes (DB Connection)
**Root cause:** RDS security group (`db-troubleshooting`) had zero inbound rules, blocking all connections to port 3306.  
**Fix:** Added a MySQL/Aurora inbound rule sourced from the EC2 instance's security group.