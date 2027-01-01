-- create_vm.applescript:
--   - Creates a VM in UTM's default storage and prints its UUID
--   - Removable drives start empty; attach_iso.applescript fills them once the VM is at its final location
--   - Args: name backend(apple|qemu) os(linux|macos|windows) arch cpus memory_mib disk_mib network(shared|bridged) interface ipsw
--   - interface and ipsw may be empty strings
on run argv
	set {vmName, vmBackend, vmOS, vmArch} to items 1 thru 4 of argv
	set vmCPUs to (item 5 of argv) as integer
	set vmMemory to (item 6 of argv) as integer
	set vmDisk to (item 7 of argv) as integer
	set {vmNetwork, vmInterface, vmIpsw} to items 8 thru 10 of argv

	tell application "UTM"
		if vmNetwork is "bridged" then
			set netConfig to {mode:bridged, host interface:vmInterface}
		else
			set netConfig to {mode:shared}
		end if

		if vmBackend is "apple" and vmOS is "macos" then
			set vmConfig to {name:vmName, os:macOS, cpu cores:vmCPUs, memory:vmMemory, drives:{{guest size:vmDisk}}, network interfaces:{netConfig}}
			if vmIpsw is not "" then set vmConfig to vmConfig & {macRecoveryIpsw:(POSIX file vmIpsw)}
			set newVM to make new virtual machine with properties {backend:apple, configuration:vmConfig}
		else if vmBackend is "apple" then
			set vmConfig to {name:vmName, os:linux, cpu cores:vmCPUs, memory:vmMemory, drives:{{removable:true}, {guest size:vmDisk}}, network interfaces:{netConfig}, displays:{{dynamic resolution:true}}}
			set newVM to make new virtual machine with properties {backend:apple, configuration:vmConfig}
		else if vmOS is "windows" then
			set vmConfig to {name:vmName, architecture:vmArch, cpu cores:vmCPUs, memory:vmMemory, uefi:true, tpm:true, rtc local time:true, directory share mode:WebDAV, drives:{{removable:true, interface:USB}, {removable:true, interface:USB}, {guest size:vmDisk, interface:NVMe}}, network interfaces:{netConfig}, displays:{{hardware:"virtio-ramfb", dynamic resolution:true}}}
			set newVM to make new virtual machine with properties {backend:qemu, configuration:vmConfig}
		else
			set vmConfig to {name:vmName, architecture:vmArch, cpu cores:vmCPUs, memory:vmMemory, uefi:true, directory share mode:VirtFS, drives:{{removable:true}, {guest size:vmDisk}}, network interfaces:{netConfig}, displays:{{hardware:"virtio-gpu-pci", dynamic resolution:true}}}
			set newVM to make new virtual machine with properties {backend:qemu, configuration:vmConfig}
		end if
		return id of newVM
	end tell
end run
