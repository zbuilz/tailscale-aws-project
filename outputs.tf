# Some output commands to make deployment and configuration easier

output "aws_region" {
  value = var.aws_region
}

output "vpc_id" {
  value = aws_vpc.main.id
}

output "ami_id" {
  description = "AL2023 arm64 AMI the instances were launched from."
  value       = aws_instance.subnet_router.ami
}

output "subnet_router" {
  description = "EC2 1: Tailscale subnet router (Flow 1)."
  value = {
    instance_id       = aws_instance.subnet_router.id
    private_ip        = aws_instance.subnet_router.private_ip
    public_ip         = aws_instance.subnet_router.public_ip
    source_dest_check = aws_instance.subnet_router.source_dest_check
    ssm_command       = "aws ssm start-session ${local.aws_cli_profile_flag}--region ${var.aws_region} --target ${aws_instance.subnet_router.id}"
  }
}

output "ssh_device" {
  description = "EC2 2: dedicated Tailscale SSH device (Flow 2)."
  value = {
    instance_id = aws_instance.ssh_device.id
    private_ip  = aws_instance.ssh_device.private_ip
    public_ip   = aws_instance.ssh_device.public_ip
    ssm_command = "aws ssm start-session ${local.aws_cli_profile_flag}--region ${var.aws_region} --target ${aws_instance.ssh_device.id}"
  }
}

output "private_app" {
  description = "EC2 3: private HTTP resource (no public IP, no Tailscale)."
  value = {
    instance_id = aws_instance.private_app.id
    private_ip  = aws_instance.private_app.private_ip
    public_ip   = aws_instance.private_app.public_ip
    url         = "http://${aws_instance.private_app.private_ip}:${var.http_port}/"
  }
}

output "tailscale_registration_commands" {
  description = "Run inside an SSM session on each node. Opens an interactive login URL."
  value = {
    subnet_router = "sudo tailscale up --hostname=${local.router_hostname} --advertise-routes=${var.private_subnet_cidr} --ssh --advertise-tags=tag:subnet-router --accept-dns=false"
    ssh_device    = "sudo tailscale up --hostname=${local.ssh_device_hostname} --ssh --advertise-tags=tag:ssh-demo --accept-dns=false"
  }
}

output "demo_commands" {
  description = "Run from the Mac once Tailscale registration and route approval are done."
  value = {
    flow1_subnet_routing = "curl -s http://${aws_instance.private_app.private_ip}:${var.http_port}/"
    flow2_tailscale_ssh  = "tailscale ssh ec2-user@${local.ssh_device_hostname}"
    router_inspection    = "tailscale ssh ec2-user@${local.router_hostname}"
  }
}
