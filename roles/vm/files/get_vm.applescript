-- get_vm.applescript:
--   - Prints one key=value line per setting of a VM, so Ansible can compare it with the config
--   - share= is printed once per shared directory
--   - Reads lists into variables before counting them, because UTM counts a nested list as 0
--   - Converts paths outside the UTM block, because UTM cannot resolve "POSIX path of"
--   - Args: uuid
on run argv
	tell application "UTM"
		set vm to virtual machine id (item 1 of argv)
		set cfg to configuration of vm
		set vmBackend to "qemu"
		if backend of vm is apple then set vmBackend to "apple"
		set vmStatus to "running"
		if status of vm is stopped then set vmStatus to "stopped"
		set netMode to "none"
		set netInterface to ""
		set netAddress to ""
		set nets to network interfaces of cfg
		if (count of nets) > 0 then
			set net to item 1 of nets
			set netMode to "other"
			set netAddress to address of net
			if mode of net is shared then set netMode to "shared"
			if mode of net is bridged then
				set netMode to "bridged"
				set netInterface to host interface of net
			end if
		end if
		set out to {"backend=" & vmBackend, "status=" & vmStatus, "cpus=" & (cpu cores of cfg), "memory=" & (memory of cfg), "network=" & netMode, "interface=" & netInterface, "address=" & netAddress}
		set vmFile to file of vm
		set sharedFolders to registry of vm
	end tell
	set end of out to "file=" & (POSIX path of vmFile)
	repeat with sharedFolder in sharedFolders
		set end of out to "share=" & (POSIX path of (contents of sharedFolder))
	end repeat
	set AppleScript's text item delimiters to linefeed
	return out as text
end run
