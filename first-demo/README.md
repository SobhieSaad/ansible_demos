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

No servers? See [Create 2 local test servers](#optional-create-2-local-test-servers-with-multipass) below.

## Optional: create 2 local test servers with Multipass

[Multipass](https://canonical.com/multipass) runs real Ubuntu VMs on your Mac, so `apt`, `sudo`, SSH and Apache work just as they do on a cloud server. Two small VMs use about 2 GB of RAM.

### 1. Install Multipass

```bash
brew install --cask multipass
```

### 2. Create a cloud-init file that adds your SSH key

This puts your public key on the VMs when they're created, so you can skip `ssh-copy-id`:

```bash
cat > cloud-init.yml <<EOF
ssh_authorized_keys:
  - $(cat ~/.ssh/id_ed25519.pub)
EOF
```

### 3. Launch the two VMs

```bash
multipass launch --name server1 --cpus 1 --memory 1G --disk 5G --cloud-init cloud-init.yml
multipass launch --name server2 --cpus 1 --memory 1G --disk 5G --cloud-init cloud-init.yml
```

### 4. Get their IP addresses

```bash
multipass list
```

```
Name      State     IPv4            Image
server1   Running   192.168.64.2    Ubuntu 24.04 LTS
server2   Running   192.168.64.3    Ubuntu 24.04 LTS
```

### 5. Put the IPs in the inventory

Edit `inventory.ini` with the IPs from `multipass list`. The user is `ubuntu`:

```ini
[webservers]
server1 ansible_host=192.168.64.2 ansible_user=ubuntu
server2 ansible_host=192.168.64.3 ansible_user=ubuntu
```

The `ubuntu` user already has passwordless `sudo`, so you won't need `-K`.

### 6. Accept each VM's host key

SSH into each VM once and answer `yes`. This saves the VM's host key to `known_hosts`:

```bash
ssh ubuntu@192.168.64.2 exit
ssh ubuntu@192.168.64.3 exit
```

Now skip to [Test the connection](#3-test-the-connection).

### Check the VMs

A new VM shows `Starting` with no IP for a minute or so. Wait until it shows `Running` with an IPv4 address.

```bash
# Is each VM running, and what is its IP?
multipass list
multipass info server1          # CPU, memory, disk and IP for one VM

# Can you get in?
multipass shell server1         # opens a shell without SSH
ssh ubuntu@<server1-ip>         # the way Ansible connects

# Can Ansible reach them? (run from first-demo/)
ansible webservers -m ping
```

After you run the playbook, check that Apache is running:

```bash
ansible webservers -a "systemctl is-active apache2" -b
curl http://<server1-ip>        # should return Apache's default page
```

### Stop or delete the VMs

To free up RAM and keep the VMs for later:

```bash
multipass stop server1 server2
multipass start server1 server2     # start them again
```

To delete them completely when you're done:

```bash
multipass delete --purge server1 server2

# Remove their saved host keys
ssh-keygen -R <server1-ip>
ssh-keygen -R <server2-ip>
```

Removing the host keys matters if you create new VMs later. They may get the same IPs but with new host keys, and SSH will then fail with `Host key verification failed`.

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

### `No route to host` with Multipass VMs on macOS

`multipass shell`, `multipass exec`, `ssh` and `ping` all fail with an error like this, even though `multipass list` shows the VMs as `Running` with IPs:

```
shell failed: ssh connection failed: 'Failed to connect: No route to host'
ssh: connect to host 192.168.252.2 port 22: No route to host
```

**Cause:** macOS's **Local Network** privacy setting is blocking your apps from reaching the VMs. When an app isn't allowed to use the local network, macOS makes its connections fail with "No route to host". It can block your terminal, VS Code and the Multipass background service (`multipassd`).

**Fix:**

1. Open **System Settings → Privacy & Security → Local Network**.
2. Turn it on for **Terminal** (or whichever terminal app you use), **Visual Studio Code**, and **multipassd** if it's listed.
3. Restart the Multipass service so the change takes effect:
   ```bash
   sudo launchctl kickstart -k system/com.canonical.multipassd
   ```
   If `multipassd` wasn't in the list in step 2, macOS should now ask whether to allow it.
4. Quit and reopen Terminal and VS Code, then try again:
   ```bash
   multipass shell server1
   ssh ubuntu@<server1-ip> exit
   ```

**Rule out other causes:** if it still fails, check these:

```bash
# Is the macOS firewall on?
/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate

# Is a VPN connected? (VPNs often block local networks)
scutil --nc list

# Is a network filter app installed (e.g. Little Snitch, LuLu)?
systemextensionsctl list
```

**Check the VM users:** once you can connect, confirm that each VM has the `ubuntu` user with `sudo` rights:

```bash
multipass exec server1 -- id
multipass exec server2 -- id
```

Each should show `uid=1000(ubuntu)` and list the `sudo` group. That matches `ansible_user=ubuntu` in `inventory.ini`.
