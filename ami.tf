# Pull in latest Amazon Linux 2023 arm64
data "aws_ssm_parameter" "al2023_arm64" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
}

locals {
  name = var.project_name

  # Normal AMI ID which is public data, avoid marking it sensitive
  al2023_ami_id = data.aws_ssm_parameter.al2023_arm64.insecure_value

  # Fixed private IPs keep the demo commands and diagram stable across rebuilds
  router_private_ip     = cidrhost(var.public_subnet_cidr, 10)
  ssh_device_private_ip = cidrhost(var.public_subnet_cidr, 20)
  private_app_ip        = cidrhost(var.private_subnet_cidr, 10)

  # Tailnet device names, set via `tailscale up --hostname=...` (see outputs.tf)
  router_hostname     = "ts-subnet-router"
  ssh_device_hostname = "ts-ssh-device"

  # Only add --profile to printed AWS CLI commands when a profile is set
  aws_cli_profile_flag = var.aws_profile != "" ? "--profile ${var.aws_profile} " : ""
}
