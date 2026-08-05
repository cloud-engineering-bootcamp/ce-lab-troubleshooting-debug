#!/usr/bin/env bash
# Diagnostic helper for Lab M2.09.
# This script is read-only: it does not modify AWS resources.

set -Eeuo pipefail

AWS_REGION="${AWS_REGION:-us-east-1}"
AWS_PAGER=""
export AWS_PAGER

usage() {
  cat <<'EOF'
Usage:
  debugging-commands.sh identity
  debugging-commands.sh instance INSTANCE_ID
  debugging-commands.sh status INSTANCE_ID
  debugging-commands.sh security-group SG_ID [SG_ID...]
  debugging-commands.sh subnet SUBNET_ID
  debugging-commands.sh nacl SUBNET_ID
  debugging-commands.sh project [PROJECT_TAG]
  debugging-commands.sh port HOST PORT
  debugging-commands.sh http URL
  debugging-commands.sh logs LOG_GROUP [SINCE]
  debugging-commands.sh all INSTANCE_ID

Environment:
  AWS_REGION defaults to us-east-1.

Examples:
  AWS_REGION=us-east-1 ./debugging-commands.sh instance i-0123456789abcdef0
  ./debugging-commands.sh port 203.0.113.10 22
  ./debugging-commands.sh http http://203.0.113.10
  ./debugging-commands.sh logs /cloudbootcamp/m209/application 15m
EOF
}

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Error: required command not found: $1" >&2
    exit 127
  }
}

identity() {
  echo "Region: $AWS_REGION"
  aws sts get-caller-identity --region "$AWS_REGION" --output json
}

instance() {
  local id=${1:?INSTANCE_ID is required}
  aws ec2 describe-instances \
    --region "$AWS_REGION" \
    --instance-ids "$id" \
    --query 'Reservations[0].Instances[0].{
      Name:Tags[?Key==`Name`]|[0].Value,
      InstanceId:InstanceId,
      State:State.Name,
      Type:InstanceType,
      VpcId:VpcId,
      SubnetId:SubnetId,
      AvailabilityZone:Placement.AvailabilityZone,
      PrivateIp:PrivateIpAddress,
      PublicIp:PublicIpAddress,
      PrivateDns:PrivateDnsName,
      PublicDns:PublicDnsName,
      SecurityGroups:SecurityGroups,
      IamProfile:IamInstanceProfile.Arn,
      KeyName:KeyName
    }' \
    --output json
}

status() {
  local id=${1:?INSTANCE_ID is required}
  aws ec2 describe-instance-status \
    --region "$AWS_REGION" \
    --instance-ids "$id" \
    --include-all-instances \
    --output table
}

security_group() {
  [[ $# -gt 0 ]] || { echo "At least one SG_ID is required" >&2; exit 2; }
  aws ec2 describe-security-groups \
    --region "$AWS_REGION" \
    --group-ids "$@" \
    --query 'SecurityGroups[].{
      GroupId:GroupId,
      GroupName:GroupName,
      Description:Description,
      VpcId:VpcId,
      Ingress:IpPermissions,
      Egress:IpPermissionsEgress,
      Tags:Tags
    }' \
    --output json
}

subnet() {
  local id=${1:?SUBNET_ID is required}
  echo "== Subnet =="
  aws ec2 describe-subnets \
    --region "$AWS_REGION" \
    --subnet-ids "$id" \
    --query 'Subnets[0].{
      SubnetId:SubnetId,
      VpcId:VpcId,
      Cidr:CidrBlock,
      AvailabilityZone:AvailabilityZone,
      MapPublicIpOnLaunch:MapPublicIpOnLaunch,
      AvailableAddresses:AvailableIpAddressCount,
      Tags:Tags
    }' \
    --output json

  echo "== Explicitly associated route table, if any =="
  local route_count
  route_count=$(aws ec2 describe-route-tables \
    --region "$AWS_REGION" \
    --filters "Name=association.subnet-id,Values=$id" \
    --query 'length(RouteTables)' \
    --output text)

  if [[ "$route_count" != "0" ]]; then
    aws ec2 describe-route-tables \
      --region "$AWS_REGION" \
      --filters "Name=association.subnet-id,Values=$id" \
      --query 'RouteTables[].{
        RouteTableId:RouteTableId,
        Associations:Associations,
        Routes:Routes
      }' \
      --output json
  else
    echo "No explicit association. Checking the VPC main route table."
    local vpc_id
    vpc_id=$(aws ec2 describe-subnets \
      --region "$AWS_REGION" \
      --subnet-ids "$id" \
      --query 'Subnets[0].VpcId' \
      --output text)
    aws ec2 describe-route-tables \
      --region "$AWS_REGION" \
      --filters \
        "Name=vpc-id,Values=$vpc_id" \
        "Name=association.main,Values=true" \
      --query 'RouteTables[].{
        RouteTableId:RouteTableId,
        Associations:Associations,
        Routes:Routes
      }' \
      --output json
  fi
}

nacl() {
  local id=${1:?SUBNET_ID is required}
  aws ec2 describe-network-acls \
    --region "$AWS_REGION" \
    --filters "Name=association.subnet-id,Values=$id" \
    --query 'NetworkAcls[].{
      NetworkAclId:NetworkAclId,
      IsDefault:IsDefault,
      Associations:Associations,
      Entries:Entries
    }' \
    --output json
}

project() {
  local project_tag=${1:-CloudBootcamp}
  aws ec2 describe-instances \
    --region "$AWS_REGION" \
    --filters \
      "Name=tag:Project,Values=$project_tag" \
      "Name=instance-state-name,Values=pending,running,stopping,stopped" \
    --query 'Reservations[].Instances[].{
      Name:Tags[?Key==`Name`]|[0].Value,
      InstanceId:InstanceId,
      Type:InstanceType,
      State:State.Name,
      Subnet:SubnetId,
      PrivateIp:PrivateIpAddress,
      PublicIp:PublicIpAddress,
      SGs:SecurityGroups[].GroupId
    }' \
    --output table
}

port_test() {
  local host=${1:?HOST is required}
  local port=${2:?PORT is required}
  need nc
  nc -zvw5 "$host" "$port"
}

http_test() {
  local url=${1:?URL is required}
  need curl
  curl -v --connect-timeout 10 --max-time 20 "$url"
}

logs() {
  local group=${1:?LOG_GROUP is required}
  local since=${2:-10m}
  aws logs tail "$group" \
    --region "$AWS_REGION" \
    --since "$since"
}

all() {
  local id=${1:?INSTANCE_ID is required}
  identity
  echo "== Instance =="
  instance "$id"
  echo "== Status =="
  status "$id"

  local subnet_id
  subnet_id=$(aws ec2 describe-instances \
    --region "$AWS_REGION" \
    --instance-ids "$id" \
    --query 'Reservations[0].Instances[0].SubnetId' \
    --output text)

  echo "== Subnet and routes =="
  subnet "$subnet_id"
  echo "== Network ACL =="
  nacl "$subnet_id"

  echo "== Attached security groups =="
  mapfile -t sg_ids < <(aws ec2 describe-instances \
    --region "$AWS_REGION" \
    --instance-ids "$id" \
    --query 'Reservations[0].Instances[0].SecurityGroups[].GroupId' \
    --output text | tr '\t' '\n')

  if [[ ${#sg_ids[@]} -gt 0 ]]; then
    security_group "${sg_ids[@]}"
  fi
}

cmd=${1:-}
case "$cmd" in
  -h|--help|help|'') usage; exit 0 ;;
esac

need aws

case "$cmd" in
  identity) identity ;;
  instance) shift; instance "$@" ;;
  status) shift; status "$@" ;;
  security-group|sg) shift; security_group "$@" ;;
  subnet|routes) shift; subnet "$@" ;;
  nacl) shift; nacl "$@" ;;
  project) shift; project "$@" ;;
  port) shift; port_test "$@" ;;
  http) shift; http_test "$@" ;;
  logs) shift; logs "$@" ;;
  all) shift; all "$@" ;;
  *) echo "Unknown command: $cmd" >&2; usage >&2; exit 2 ;;
esac
