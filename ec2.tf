# EC2 1: Tailscale subnet router (Flow 1)
resource "aws_instance" "subnet_router" {
  ami                  = local.al2023_ami_id
  instance_type        = var.instance_type
  subnet_id            = aws_subnet.public.id
  private_ip           = local.router_private_ip
  iam_instance_profile = aws_iam_instance_profile.ssm.name

  vpc_security_group_ids = [aws_security_group.subnet_router.id]

  # Required for a router to forwarded packets, carry source/destination IPs that
  # are not this instance's own, which EC2 drops unless this check is disabled.
  source_dest_check = false

  user_data = templatefile("${path.module}/templates/subnet_router.sh.tftpl", {})
  # User data only runs on first boot, so replace the instance when it changes
  user_data_replace_on_change = true

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    encrypted   = true
  }

  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "${local.name}-subnet-router", Role = "subnet-router" }
}

# EC2 2: Tailscale SSH device (Flow 2)
resource "aws_instance" "ssh_device" {
  ami                  = local.al2023_ami_id
  instance_type        = var.instance_type
  subnet_id            = aws_subnet.public.id
  private_ip           = local.ssh_device_private_ip
  iam_instance_profile = aws_iam_instance_profile.ssm.name

  vpc_security_group_ids = [aws_security_group.ssh_device.id]

  user_data = templatefile("${path.module}/templates/ssh_device.sh.tftpl", {})

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    encrypted   = true
  }

  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "${local.name}-ssh-device", Role = "tailscale-ssh-device" }
}

# EC2 3: private HTTP resource
resource "aws_instance" "private_app" {
  ami                         = local.al2023_ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private.id
  private_ip                  = local.private_app_ip
  associate_public_ip_address = false

  vpc_security_group_ids = [aws_security_group.private_app.id]

  user_data = templatefile("${path.module}/templates/private_http.sh.tftpl", {
    http_port = var.http_port
  })

  # Replace on any template changes
  user_data_replace_on_change = true

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    encrypted   = true
  }

  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "${local.name}-private-app", Role = "private-test-resource" }
}
