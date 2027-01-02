# Changelog

## Unreleased

### Added

- `playbooks/create.yml` and the `vm` role: create a Linux, macOS or Windows VM in UTM from a config file, and update its CPU, memory, network and shared folders on later runs.
- `playbooks/guest.yml` and the `guest` role: install `bindfs` in a Linux guest and mount the shared folders at boot.
- `vm_kickstart`: install Fedora unattended with a generated Kickstart file, without waiting at the boot menu.
- `guest.yml` allows SSH through firewalld, turns firewalld on, and sets the SELinux mode from `vm_selinux`.
- `vm_remote_desktop`: `guest.yml` turns on GNOME Remote Desktop, opens port 3389 and creates a connection file for Windows App.
- Example configs for Linux and macOS in `vms/`.
