### Scenario 2: Website Not Loading
- Can SSH to instance
- Application is running
- curl localhost:80 works
- Public access fails

**Your job:** Diagnose and fix


1. check the security group. maybe HTTP block by security group
Inbound must allow:

HTTP (80)
Source: 0.0.0.0/0

If HTTPS:
443

2. verify Nginx
sudo systemctl status nginx

3. verify Listening Port
sudo ss -tulpn | grep :80

Expected:

LISTEN
0.0.0.0:80

4. verify public IP
Open:

http://PUBLIC_IP

5. test locally
curl localhost

Should return your webpage.