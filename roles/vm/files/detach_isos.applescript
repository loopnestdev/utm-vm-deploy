-- detach_isos.applescript:
--   - Removes the removable drives of a stopped VM, and keeps its disks
--   - attach_iso.applescript adds a drive again when one is needed
--   - Args: uuid
on run argv
	tell application "UTM"
		set vm to virtual machine id (item 1 of argv)
		set cfg to configuration of vm
		set keptDrives to {}
		repeat with d in (drives of cfg)
			if not (removable of d) then set end of keptDrives to {id:(id of d)}
		end repeat
		set keptCount to count of keptDrives
		if keptCount is 0 then error "The VM has no disk, so nothing was changed."
		update configuration vm with {drives:keptDrives}
	end tell
end run
