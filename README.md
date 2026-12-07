# Tailscale Project - Tailscale Subnet Router + Tailscale SSH on AWS 

Two independent demonstrations, provisioned with Terraform in a small AWS VPC:

1. **Subnet routing (Flow 1)**: my Mac reaches a private EC2 instance (no public IP, no Tailscale, no internet) by its private VPC IP, through a Tailscale subnet router.
2. **Tailscale SSH (Flow 2)**: my Mac opens an SSH session to a separate EC2 instance using Tailscale identity instead of SSH keys or an open port 22.

## Architecture of Tailscale AWS project

![Architecture of Tailscale AWS project](docs/architecture.png)

The blue lines are the WireGuard tunnels drawn logically. Physically they go over the internet and through the internet gateway, either as direct UDP or relayed through a Tailscale DERP server.

## Why I chose this approach

- The flows cover two of the most common ways people use Tailscale on AWS, which are reaching things that can't run Tailscale (a private instance behind a subnet router), and not needing SSH keys on things that can (Tailscale SSH).
- There are two separate Tailscale instances on purpose. The subnet router handles Flow 1 and the SSH device handles Flow 2, so neither is on the other's path. I mainly did this so I can demo, break or reason about them independently. The third instance has no public IP, no Tailscale and no internet, which makes it a clean test that the router is the only way in.
- I used Terraform because I wanted the whole environment to be repeatable. With a `plan` and `apply` it builds the VPC, subnets, security groups, IAM and three instances, and can all be removed with one `destroy`. I applied and re-applied changes throughout testing without needing to click through the console.
- Each instance sets itself up at first boot from a `.tftpl` template passed in as user data. The router turns on IP forwarding and installs Tailscale, the SSH box just installs Tailscale, and the private box starts a small Python service on the port set in a Terraform variable. I optimized the scripts to stay simple but effective.
- The subnet router drops forwarded packets by default in its template, as Tailscale's docs advise. Tailscale's own rules still let tailnet traffic in and the replies back out, so Flow 1 keeps working.
- I left subnet route SNAT on (the default). The private instance sees traffic coming from the router (`10.20.1.10`), so replies go back through the router over the normal VPC local route and the private subnet needs no route for `100.64.0.0/10`.
- The tailnet policy is least privilege. Devices are tagged (`tag:subnet-router`, `tag:ssh-demo`) and only my user is granted access: tcp/8080 to `10.20.2.0/24` for Flow 1 and tcp/22 to the SSH device for Flow 2. Tailscale SSH is check mode (browser re-auth) and `ec2-user` only, no root. The policy is in `tailscale-policy.hujson` and includes tests that the private instance can't be reached on port 22 and that the servers can't connect back to my laptop.
- The nodes are registered over SSM Session Manager. `tailscale up` needs a one-time interactive login, and I wanted to get a shell on the instances without opening port 22 or creating key pairs. SSM works over outbound HTTPS and IAM, so the security groups can stay closed. Registering by hand also means no Tailscale auth key is in Terraform state or user data.
- No security group has a default inbound rule except one, which is the private instance that accepts tcp/8080 from the router's security group only. Inbound UDP 41641 is optional behind a variable, since Tailscale seems to fall back to DERP relays without it and it could be a potential demo opportunity to show direct wireguard connection vs DERP relay.


## What I would change if given more time

- Remove the single point of failure. Everything is in one availability zone and there is one router. I would add a second subnet router in another AZ advertising the same route so Tailscale can fail over.
- add `autoApprovers` so the router's `10.20.2.0/24` route is approved automatically for `tag:subnet-router`. I approved the route by hand here so the step can be visible in the demo.
- Add logging and monitoring. On the AWS side, CloudWatch alarms for things such as instance status, network and CPU metrics. Also add VPC Flow Logs to see forwarded traffic. On the Tailscale side, configuration audit logs are on by default, and network flow logs (a paid plan feature) could be streamed to a SIEM.
- If clients actually need IPv6 through the router, I would turn on IPv6 forwarding (`net.ipv6.conf.all.forwarding = 1`) and advertise an IPv6 range.
- Enable UDP GRO forwarding on the subnet router if throughput matters.
- Remote state in S3 with locking instead of local state would also be a small cleanup if more than one person needed to work on this.

## Deployment guide

You need Terraform, AWS credentials, a Tailscale account and the Tailscale client on your Mac.

1. `export AWS_PROFILE=<your profile>`, then `terraform init` and `terraform apply`.
2. Paste `tailscale-policy.hujson` into the Tailscale admin console (Access controls) and replace `you@example.com` with your login.
3. Register the router and the SSH device over SSM with the `tailscale up` commands from `terraform output tailscale_registration_commands`.
4. Approve the `10.20.2.0/24` route on the router in the admin console (not needed if you've set up autoApprovers for it).
5. From your Mac, run the commands from `terraform output demo_commands`.
