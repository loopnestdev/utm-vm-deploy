-- attach_iso.applescript:
--   - Puts one or more ISOs in the removable drives of a stopped VM, adding drives when there are too few
--   - Passes every other drive back by id, because UTM removes drives missing from the list
--   - Reads the configuration into a variable first, because UTM cannot resolve "drives of configuration of vm" directly
--   - Args: uuid iso_path [iso_path ...]
on run argv
	set isoFiles to {}
	repeat with i from 2 to (count of argv)
		set end of isoFiles to POSIX file (item i of argv)
	end repeat
	set nextIso to 1
	set isoCount to count of isoFiles
	tell application "UTM"
		set vm to virtual machine id (item 1 of argv)
		set cfg to configuration of vm
		set newDrives to {}
		repeat with d in (drives of cfg)
			if (removable of d) and nextIso ≤ isoCount then
				set end of newDrives to {id:(id of d), source:(item nextIso of isoFiles)}
				set nextIso to nextIso + 1
			else
				set end of newDrives to {id:(id of d)}
			end if
		end repeat
		repeat with i from nextIso to isoCount
			set end of newDrives to {removable:true, source:(item i of isoFiles)}
		end repeat
		update configuration vm with {drives:newDrives}
	end tell
end run
