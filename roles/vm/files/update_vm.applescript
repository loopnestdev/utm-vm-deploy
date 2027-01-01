-- update_vm.applescript:
--   - Applies CPU, memory and network settings to a stopped VM
--   - Updates network interface 0 in place, so its MAC address is kept
--   - Reads lists into variables before counting them, because UTM counts a nested list as 0
--   - Args: uuid cpus memory_mib network(shared|bridged) interface
on run argv
	set vmCPUs to (item 2 of argv) as integer
	set vmMemory to (item 3 of argv) as integer
	tell application "UTM"
		set vm to virtual machine id (item 1 of argv)
		if (item 4 of argv) is "bridged" then
			set netConfig to {mode:bridged, host interface:(item 5 of argv)}
		else
			set netConfig to {mode:shared}
		end if
		set cfg to configuration of vm
		set nets to network interfaces of cfg
		if (count of nets) > 0 then set netConfig to netConfig & {index:0}
		update configuration vm with {cpu cores:vmCPUs, memory:vmMemory, network interfaces:{netConfig}}
	end tell
end run
