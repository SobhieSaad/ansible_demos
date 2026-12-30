# First Ansible Demo: VM Setup

An Ansible playbook that prepares Debian/Ubuntu servers over SSH. On each server it:

1. Installs `python3-pip`
2. Creates a `basic-http-server` directory in the SSH user's home directory
3. Installs (or upgrades) `apache2`

## Files

| File | Purpose |
|------|---------|
| `vm-setup-playbook.yml` | The playbook. It runs on the `webservers` group with `sudo` (`become: yes`). |
| `inventory.ini` | The servers to manage, their SSH users, and the SSH key to use. |
| `ansible.cfg` | Tells Ansible to use `inventory.ini`, so you don't need `-i`. |

## Requirements

- Ansible on your machine (`brew install ansible` on macOS)
- One or more Debian/Ubuntu servers you can reach over SSH
- An SSH key pair (this demo uses `~/.ssh/id_ed25519`)
- An SSH user with `sudo` rights on each server

## Setup

### 1. Add your servers to the inventory

Edit `inventory.ini` and replace the example hosts with your own:

```ini
[webservers]
server1 ansible_host=192.168.1.10 ansible_user=ubuntu
server2 ansible_host=192.168.1.11 ansible_user=ubuntu

[webservers:vars]
ansible_ssh_private_key_file=~/.ssh/id_ed25519
ansible_python_interpreter=/usr/bin/python3
```

- `server1`, `server2`: aliases that appear in Ansible's output
- `ansible_host`: the server's IP address or hostname
- `ansible_user`: the user Ansible logs in as over SSH

### 2. Copy your SSH key to each server

```bash
ssh-copy-id -i ~/.ssh/id_ed25519.pub ubuntu@192.168.1.10
```

This lets you log in without a password. It also saves the server's host key to `~/.ssh/known_hosts`, which Ansible checks on every connection. Leave host key checking on: it stops someone else's machine from posing as your server.

### 3. Test the connection

Run these commands from this folder (`first-demo/`), so Ansible picks up `ansible.cfg`:

```bash
ansible webservers -m ping
```

Each server should reply with `"ping": "pong"`.

## Run the playbook

```bash
ansible-playbook vm-setup-playbook.yml
```

If `sudo` asks for a password on your servers, add `-K` and Ansible will prompt for it:

```bash
ansible-playbook vm-setup-playbook.yml -K
```

### Useful options

```bash
# Check the syntax without connecting to any server
ansible-playbook vm-setup-playbook.yml --syntax-check

# Dry run: show what would change without changing anything
ansible-playbook vm-setup-playbook.yml --check

# Run against one server only
ansible-playbook vm-setup-playbook.yml --limit server1

# Show more detail (add more v's for more)
ansible-playbook vm-setup-playbook.yml -v
```

## Check the result

Apache serves a default page on port 80, so you can open `http://<server-ip>` in a browser or run:

```bash
curl http://192.168.1.10
```

## Troubleshooting

- **`UNREACHABLE` / `Permission denied (publickey)`:** the key isn't on the server, or `ansible_user` is wrong. Try `ssh ubuntu@<ip>` by hand.
- **`Host key verification failed`:** the server isn't in `known_hosts` yet, or its key has changed. Connect once with `ssh` to check and accept the key.
- **`Missing sudo password`:** run the playbook again with `-K`.
- **`apt` errors:** this playbook only works on Debian/Ubuntu servers.
