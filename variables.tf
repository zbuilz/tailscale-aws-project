variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile used for authentication."
  type        = string
  default     = "" # ommitted for others to plugin + public github
}

variable "availability_zone" {
  description = "Single AZ used for both subnets."
  type        = string
  default     = "us-east-1a"
}

variable "project_name" {
  description = "Prefix for resource names and the Project tag."
  type        = string
  default     = "zubair-ts-demo"
}

variable "vpc_cidr" {
  description = "VPC CIDR block."
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Public subnet: Subnet Router and Tailscale SSH device."
  type        = string
  default     = "10.20.1.0/24"
}

variable "private_subnet_cidr" {
  description = "Private subnet: private HTTP test resource. This is the route the subnet router advertises."
  type        = string
  default     = "10.20.2.0/24"
}

variable "instance_type" {
  description = "Instance type for all three instances."
  type        = string
  default     = "t4g.micro"
}

variable "http_port" {
  description = "TCP port the private test resource listens on."
  type        = number
  default     = 8080
}

variable "enable_direct_udp_ingress" {
  description = <<-EOT
    Open inbound UDP 41641 on the two Tailscale nodes. Optional: Tailscale works
    without it (NAT traversal, falling back to DERP relays). Opening it only
    improves the odds of a direct peer-to-peer path when the other peer is
    behind a restrictive NAT.
  EOT
  type        = bool
  default     = false
}
