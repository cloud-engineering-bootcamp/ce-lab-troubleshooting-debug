### Scenario 1: Can't SSH to Instance
- Instance is running
- Security group looks correct
- Connection times out

**Your job:** Diagnose and fix

1. check the security group.
Verify the inbound rule:

Type: SSH
Port: 22
Source: Your Public IP/32


2. check the EC2 instace state
aws ec2 describe-instances \
--instance-ids INSTANCE_ID \
--query "Reservations[].Instances[].State.Name"

Expected:

running



3. check network ACls inbound and outbound
Ensure the subnet allows:

Inbound

22 TCP

Outbound

Ephemeral Ports (1024-65535)

4. verify public IP
aws ec2 describe-instances \
--instance-ids INSTANCE_ID \
--query "Reservations[].Instances[].PublicIpAddress"

If blank:

Instance has no public IP.
Use a bastion host or assign an Elastic IP.

5. check SSH command
ssh -i mykey.pem ec2-user@PUBLIC_IP
