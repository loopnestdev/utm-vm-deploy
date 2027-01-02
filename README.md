# utm-vm-deploy

Create UTM virtual machines on a Mac from a config file, with Ansible. Each VM has one file in `vms/`. Running the playbook again updates the VM to match its file.

## Requirements

- UTM 5.0 or later in `/Applications`
- Ansible: `brew install ansible`, then `ansible-galaxy collection install -r requirements.yml`
- Permission to control UTM. macOS asks the first time you run a playbook. If you declined, turn UTM on under your terminal app in **System Settings > Privacy & Security > Automation**.

Run the playbooks from a terminal on the Mac itself. UTM automation does not work over SSH.

## Quick start: a Fedora VM from start to finish

This creates a Fedora Workstation VM with no clicks in the installer, then mounts your shared folders in it. Run every command from the repository folder. For other systems, start at [Create a VM](#create-a-vm).

1. Install Ansible and the collection it needs. You only do this once.

   ```bash
   brew install ansible
   ```

   ```bash
   ansible-galaxy collection install -r requirements.yml
   ```

2. Download the **Fedora Everything** ISO for ARM (aarch64) from [fedoraproject.org](https://fedoraproject.org/misc/#everything). Compare its checksum with the one in Fedora's CHECKSUM file, because the unattended installation does not check the ISO.

   ```bash
   shasum -a 256 ~/Downloads/Fedora-Everything-*.iso
   ```

3. Copy the example config. Each VM needs its own file.

   ```bash
   cp vms/fedora-ks.yml vms/my-fedora.yml
   ```

   In the copy, set at least these keys. The folders in `vm_shares` must already exist on your Mac.

   | Key | Set it to |
   | --- | --- |
   | `vm_name` | A new name, such as `my-fedora`. It is also the VM's host name |
   | `vm_iso` | Where you saved the ISO |
   | `vm_location` | The folder to keep the VM in |
   | `vm_shares` | The folders to share, and where each one appears in the VM |
   | `vm_guest_user` | The user to create in the VM |

4. Preview the VM. This changes nothing.

   ```bash
   ansible-playbook playbooks/create.yml -e @vms/my-fedora.yml --check
   ```

5. Create the VM and install Fedora. Choose a password for the VM's user when asked. The installation takes about 6 minutes, then the VM starts by itself.

   ```bash
   ansible-playbook playbooks/create.yml -e @vms/my-fedora.yml
   ```

6. When the login screen appears, connect once with SSH and answer `yes` to trust the new VM. Ansible cannot ask this question itself when it logs in with a password.

   ```bash
   ssh fedora@my-fedora.local exit
   ```

7. Mount the shared folders, and set up the firewall and SELinux. Type the password from step 5 at `SSH password:`, then press Return at `BECOME password:`. To avoid typing it on every run, see [Save the guest password](#save-the-guest-password).

   ```bash
   ansible-playbook playbooks/guest.yml -e @vms/my-fedora.yml --ask-pass --ask-become-pass
   ```

8. Check the result. The shared folders should be listed, followed by the SELinux mode and `active` for the firewall.

   ```bash
   ssh fedora@my-fedora.local "findmnt -t fuse.bindfs,fuse,virtiofs; getenforce; systemctl is-active firewalld"
   ```

To change CPUs, memory, network or shared folders later, shut the VM down, edit its file and repeat step 5. Repeat step 7 with the VM running if you changed the shared folders.

## Create a VM

1. Copy an example and edit it. `linux.example.yml` documents every key.

   ```bash
   cp vms/linux.example.yml vms/ubuntu-dev.yml
   ```

2. Preview, then create the VM.

   ```bash
   ansible-playbook playbooks/create.yml -e @vms/ubuntu-dev.yml --check
   ```

   ```bash
   ansible-playbook playbooks/create.yml -e @vms/ubuntu-dev.yml
   ```

3. Install the OS in the UTM window. Linux and Windows installers are interactive, except for [unattended Fedora](#install-fedora-unattended). macOS is installed by the playbook, and only its setup assistant is left.

4. Eject the ISO in UTM after installing, or the VM may boot the installer again.

## Install Fedora unattended

Set `vm_kickstart: true` to install Fedora without any questions. `vms/fedora-ks.yml` is a working example.

Use the **Fedora Everything** (or Server) ISO from [fedoraproject.org](https://fedoraproject.org/misc/#everything). Live ISOs, including Workstation Live, cannot be installed this way. The Everything ISO still installs the Workstation desktop by default. Change `vm_kickstart_packages` for something else.

`create.yml` asks for the guest user's password, installs Fedora, removes the installer and starts the finished VM. It waits up to an hour; a Workstation install took about 6 minutes in testing. Then run `guest.yml` to mount the shared folders.

- Fedora is set up with your user in the `wheel` group, SSH turned on and allowed through the firewall, and the root account locked.
- Only a hash of the password is used. It is on a temporary disk that the playbook deletes after the installation. If the installation fails, the error message says where that disk is, so you can delete it.
- The VM's window shows the installer's progress. You don't need to choose anything: the boot menu starts **Install Fedora** after 5 seconds, and skips the installer's check of the ISO.
- The installation stops if the VM's disk already has partitions, so it cannot erase an installed system.
- SSH accepts the password. On a `bridged` network, every device on your network can try to log in, so choose a strong password or use `vm_network: shared`.
- To run without the password question, set `vm_guest_password_hash` to a SHA-512 crypt hash, kept in an encrypted file as in [Save the guest password](#save-the-guest-password). Do not put it in `vms/`.

## Mount shared folders in a Linux guest

If you installed Linux yourself, first create the user named in `vm_guest_user` and turn on SSH. On Fedora, that is `sudo systemctl enable --now sshd`. Then run:

```bash
ansible-playbook playbooks/guest.yml -e @vms/ubuntu-dev.yml --ask-pass --ask-become-pass
```

Type the guest user's password at `SSH password:`, and press Return at `BECOME password:` to use it again. If you log in with an SSH key, leave out `--ask-pass`.

Before the first run with a password, connect once with `ssh <vm_guest_user>@<vm_name>.local exit` and answer `yes`. If you reinstalled a VM under the same name, first remove its old key with `ssh-keygen -R <vm_name>.local`.

The playbook finds the VM by its DHCP lease or as `<vm_name>.local`. If it cannot, set `vm_guest_host`. "No route to host" usually means macOS is blocking your terminal app: turn it on in **System Settings > Privacy & Security > Local Network**, then quit and reopen it.

The playbook also allows SSH through firewalld and turns firewalld on, in guests that have it, and sets the SELinux mode if you set `vm_selinux`.

For the shared folders, it installs `bindfs` (and `fuse` on Fedora and RHEL) and adds the folders to `/etc/fstab`, so they mount at every boot. Each folder appears at `/mnt/<folder name>` unless you set `mount_point`. `bindfs` makes the files belong to the guest user, because they otherwise arrive owned by your Mac user's ID.

- `bindfs` must be in the guest's package repositories. Debian, Ubuntu and Fedora have it. RHEL and its rebuilds need EPEL first, and their kernels have no 9p driver, so use `vm_hypervisor: apple` there.
- `read_only` is applied inside the guest. An administrator in the guest can still write to the folder.
- Removing a folder from `vm_shares` stops UTM sharing it, but its line stays in the guest's `/etc/fstab`.

### Connect with remote desktop

Set `vm_remote_desktop: true` to use the GNOME desktop of a guest, such as Fedora Workstation, from **Windows App** on your Mac. The app is free in the App Store. It was called Microsoft Remote Desktop before.

1. Run `guest.yml`. The first time, it asks you to choose a remote desktop password. Use a different one from the login password, because GNOME stores it in the guest in a form that the guest's administrator can read.
2. In Windows App, import `output/<vm_name>.rdp`, which the playbook created. Use this file instead of adding the PC by hand: it has the setting `use redirection server name:i:1`, which GNOME needs.
3. Connect, and log in with `vm_guest_user` and the remote desktop password. Accept the certificate warning if the name or address is your VM's. The guest makes its own certificate.
4. Log in again on the GNOME login screen, with the user's normal password.

- Nobody has to be logged in to the VM, and remote desktop starts at every boot. Log out in the VM's own window before you connect.
- If GNOME asks for a password to update firmware information, choose **Cancel**.
- On a `bridged` network, every device on your network can reach port 3389, so choose a strong password.
- To change the password, set `vm_rdp_password` in the encrypted file described below and run `guest.yml` again.
- Setting `vm_remote_desktop` back to `false` does not turn it off. Run `sudo systemctl disable --now gnome-remote-desktop` in the guest.

### Save the guest password

To run `guest.yml` without typing the guest password each time, keep it in a file encrypted with Ansible Vault. Git ignores the `secrets/` folder. Never put the password in `vms/`, because those files are plain text.

1. Create the encrypted file. You choose a vault password, then an editor opens.

   ```bash
   mkdir -p secrets
   ```

   ```bash
   ansible-vault create secrets/my-fedora.yml
   ```

2. Add these two lines. Keep the single quotes, and type any `'` in the password twice.

   ```yaml
   ansible_password: 'your-guest-password'
   ansible_become_password: "{{ ansible_password }}"
   ```

   If you use remote desktop, you can also add `vm_rdp_password: 'your-remote-desktop-password'`.

3. Run the playbook with both files. It asks only for the vault password.

   ```bash
   ansible-playbook playbooks/guest.yml -e @vms/my-fedora.yml -e @secrets/my-fedora.yml --ask-vault-pass
   ```

This only tells Ansible the password. To change it in the VM, run `passwd` there, then update the file with `ansible-vault edit secrets/my-fedora.yml`.

### Other guests

macOS guests need no setup: shared folders appear under `/Volumes/My Shared Files`. Windows guests need the SPICE guest tools.

## Settings

| Key | Values | Can change later |
| --- | --- | --- |
| `vm_os` | `linux`, `macos`, `windows` | No |
| `vm_name` | Unique in UTM | No, a new name creates a new VM |
| `vm_hypervisor` | `apple`, `qemu` | No |
| `vm_arch` | QEMU architecture, default `aarch64` | No |
| `vm_cpus`, `vm_memory_mib` | Numbers | Yes |
| `vm_disk_gib` | Number | No |
| `vm_location` | Folder, default UTM's storage | No |
| `vm_iso` | ISO, or IPSW for macOS | Only with `-e vm_attach_iso=true` |
| `vm_network` | `shared`, `bridged` | Yes |
| `vm_bridge_interface` | Default: the Wi-Fi interface | Yes |
| `vm_shares` | List of folders | Yes |
| `vm_share_root` | Parent folder, QEMU only | Yes |
| `vm_start` | Default `true` | Yes |
| `vm_guest_user`, `vm_guest_host` | SSH login for `guest.yml` | Yes |
| `vm_selinux` | `enforcing`, `permissive`, default the guest's own | Yes, with `guest.yml` |
| `vm_remote_desktop` | Default `false`. Needs a guest with GNOME | Yes, with `guest.yml` |
| `vm_kickstart` and its options | See `linux.example.yml` | No |

Shut the VM down before changing its settings. The playbook stops with a message if it is running.

To attach the ISO to an existing VM, for example to reinstall it or after a run that failed partway, add `-e vm_attach_iso=true`.

The config can also be JSON: `-e @vms/ubuntu-dev.json`.

## Choosing a hypervisor

| | `apple` | `qemu` |
| --- | --- | --- |
| Guests | Linux, macOS | Linux, Windows |
| Architecture | Same as the Mac | Any |
| Shared folders | Any number | One |

To share several folders with a QEMU guest, set `vm_share_root` to a parent of all of them. The guest can then read and write everything in that parent, so keep it narrow.

## How it works

`utmctl` lists, starts and deletes VMs, but it cannot create or configure them. Those steps use UTM's AppleScript interface, through the scripts in `roles/vm/files`.

UTM always creates a VM in its own storage. For a VM with `vm_location`, the playbook creates a temporary VM named `<vm_name> (staging)`, exports a copy to your folder, gives the copy its own name and ID, and opens it in UTM. It then deletes the staging VM. Set `vm_keep_staging: true` to keep it.

Linux VMs on Apple Virtualization use a staging VM even without `vm_location`. UTM creates them with the keyboard and mouse turned off, and the scripting interface cannot turn them on, so the playbook does it in the copy.

| Path | Purpose |
| --- | --- |
| `playbooks/create.yml` | Create or update a VM |
| `playbooks/guest.yml` | Mount shared folders in a Linux guest, set its firewall and SELinux mode, and turn on remote desktop |
| `roles/vm` | Everything that talks to UTM |
| `roles/guest` | Packages and mounts inside Linux |
| `vms/` | One config file per VM |
| `output/` | Connection files for Windows App. Not in git |
| `secrets/` | Encrypted guest passwords, if you save them. Not in git |
