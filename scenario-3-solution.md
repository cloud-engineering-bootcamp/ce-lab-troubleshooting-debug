### Scenario 3: Application Crashes
- Starts successfully
- Crashes after 30 seconds
- Error: "Cannot connect to database"

**Your job:** Diagnose and fix

1. check logs
journalctl -u app


2. check database it should show connected. if timeout then security group problem
nc -zv DATABASE_PRIVATE_IP 3306

Should show:

Connected

If timeout:

Security group problem.

3. verify security groups 

4. verify database address
Check:

DB_HOST
DB_PORT
DB_USER
DB_PASSWORD

A common issue is using:

localhost

instead of the database's private IP or endpoint.


