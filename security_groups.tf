locals {
  # Outbound configs for Tailscale nodes as per:
  # https://tailscale.com/docs/reference/faq/firewall-ports:
  #   tcp/443  coordination server (fallback), DERP relays. Also for SSM endpoints, dnf repos
  #   tcp/80   coordination server (preferred, encrypted transport), captive portal check
  #   udp/all  Tailscale asks for "UDP from :41641 to *:*"
  tailscale_node_egress = {
    https = { ip_protocol = "tcp", from_port = 443, to_port = 443, description = "Tailscale control and DERP, SSM, package repos" }
    http  = { ip_protocol = "tcp", from_port = 80, to_port = 80, description = "Tailscale control (preferred), captive portal check" }
    udp   = { ip_protocol = "udp", from_port = 0, to_port = 65535, description = "Direct WireGuard from src 41641 to any peer port, also STUN 3478 as per tailscale docs." }
  }
}


# EC2 1: subnet router
resource "aws_security_group" "subnet_router" {
  name        = "${local.name}-subnet-router"
  description = "Tailscale subnet router: outbound only, plus tcp/${var.http_port} to the private resource"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${local.name}-subnet-router" }
}

resource "aws_vpc_security_group_egress_rule" "subnet_router_internet" {
  for_each = local.tailscale_node_egress

  security_group_id = aws_security_group.subnet_router.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = each.value.ip_protocol
  from_port         = each.value.from_port
  to_port           = each.value.to_port
  description       = each.value.description
}

resource "aws_vpc_security_group_egress_rule" "subnet_router_to_private_app" {
  security_group_id            = aws_security_group.subnet_router.id
  referenced_security_group_id = aws_security_group.private_app.id
  ip_protocol                  = "tcp"
  from_port                    = var.http_port
  to_port                      = var.http_port
  description                  = "Tailnet traffic to the private HTTP resource"
}

resource "aws_vpc_security_group_ingress_rule" "subnet_router_wireguard" {
  count = var.enable_direct_udp_ingress ? 1 : 0

  security_group_id = aws_security_group.subnet_router.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "udp"
  from_port         = 41641
  to_port           = 41641
  description       = "Optional: improves direct WireGuard connectivity"
}

# EC2 2: dedicated Tailscale SSH device (independent of the routing path)
resource "aws_security_group" "ssh_device" {
  name        = "${local.name}-ssh-device"
  description = "Tailscale SSH device: outbound only, no public SSH"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${local.name}-ssh-device" }
}

resource "aws_vpc_security_group_egress_rule" "ssh_device_internet" {
  for_each = local.tailscale_node_egress

  security_group_id = aws_security_group.ssh_device.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = each.value.ip_protocol
  from_port         = each.value.from_port
  to_port           = each.value.to_port
  description       = each.value.description
}

resource "aws_vpc_security_group_ingress_rule" "ssh_device_wireguard" {
  count = var.enable_direct_udp_ingress ? 1 : 0

  security_group_id = aws_security_group.ssh_device.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "udp"
  from_port         = 41641
  to_port           = 41641
  description       = "Optional: improves direct WireGuard connectivity"
}


# EC2 3: private HTTP resource. Single ingress rule, no egress rules.
resource "aws_security_group" "private_app" {
  name        = "${local.name}-private-app"
  description = "Private HTTP resource: tcp/${var.http_port} from the subnet router SG only"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${local.name}-private-app" }
}

resource "aws_vpc_security_group_ingress_rule" "private_app_from_router" {
  security_group_id            = aws_security_group.private_app.id
  referenced_security_group_id = aws_security_group.subnet_router.id
  ip_protocol                  = "tcp"
  from_port                    = var.http_port
  to_port                      = var.http_port
  description                  = "HTTP from the subnet router only"
}
