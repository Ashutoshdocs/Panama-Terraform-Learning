# Shared modules

- `vm`: Creates a VNet/subnet, subnet NSG, two Linux VMs using administrator password authentication, public IPs, and Nginx pages on port 30080.
- `lb`: Creates a Standard public Load Balancer and an empty backend pool.
- `lb_config`: Attaches supplied NICs to the pool and creates an HTTP health probe and TCP forwarding rule.

The runnable examples are under `projects/`. The `04-fresh` root composes the modules in order.
