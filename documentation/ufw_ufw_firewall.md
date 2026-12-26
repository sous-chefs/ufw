# ufw_ufw_firewall

Manage Uncomplicated Firewall (UFW) on Debian and Ubuntu hosts.

## Actions

| Action | Description |
| --- | --- |
| `:create` | Installs UFW, enables the firewall, and applies the resolved rule set (default) |
| `:delete` | Disables UFW, resets its rules, and purges the package |

## Properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `firewall_name` | String | `name property` | Logical firewall name passed to the `firewall` cookbook resources |
| `rules` | Array, Hash | `{}` | Explicit firewall rules to apply |
| `allow_ssh` | true, false | `true` | Adds automatic SSH access before custom rules |
| `data_bag_name` | String, nil | `nil` | Data bag to scan for additional rules keyed by role or recipe name |
| `collect_recipe_rules` | true, false | `false` | Merges legacy `node['<recipe>']['firewall']['rules']` values into the final rule set |
| `securitylevel` | String, nil | `nil` | Enables SecurityLevel role validation before applying rules |
| `ssh_port` | Integer | `22` | TCP listener port for automatic SSH access. |
| `ssh_sources` | Array | all sources | Non-empty list of permitted IPs or CIDRs. Duplicate entries are ignored. |
| `ssh_interface` | String | any | Incoming management interface. |
| `ssh_destination` | String | any | Local management IP or network. |
| `ssh_logging` | Symbol | unset | Log `:connections` or `:packets` for automatic SSH access. |

## Rule ports

Choose one destination selector per rule. Use `port` or `dest_port` for a single port or list, or `port_range` for an inclusive increasing range with an explicit TCP or UDP protocol.
Use `source_port` independently for a single source port or list. Ports must be decimal numbers from 1 to 65535.
[UFW](https://manpages.debian.org/bookworm/ufw/ufw.8.en.html) accepts up to 15 distinct ports per list with TCP (default) or UDP.

```ruby
ufw_firewall 'default' do
  rules(
    web: { port: [80, 443] },
    media: { protocol: :udp, port_range: '6000..6010' },
    dns: { protocol: :udp, source: '192.0.2.1', source_port: 53, dest_port: 5353 }
  )
end
```

## Examples

### Restrict automatic SSH access

Confirm that the management connection matches these settings before applying them.
With `allow_ssh false` all automatic SSH settings are ignored. Explicit rules remain independent.

```ruby
ufw_firewall 'default' do
  ssh_port 2222
  ssh_sources ['192.0.2.0/24', '198.51.100.10']
  ssh_interface 'mgmt0'
  ssh_destination '203.0.113.1'
  ssh_logging :connections
end
```

### Basic usage

```ruby
ufw_firewall 'default' do
  rules(
    [
      { 'http' => { 'port' => '80' } },
      { 'https' => { 'port' => '443' } },
    ]
  )
  action :create
end
```

### Merge in data bag rules

```ruby
ufw_firewall 'default' do
  data_bag_name 'firewall'
  action :create
end
```

### Remove UFW and reset the firewall

```ruby
ufw_firewall 'default' do
  action :delete
end
```
