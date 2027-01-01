-- set_shares.applescript:
--   - Replaces the shared directories of a VM; no paths clears them
--   - Args: uuid [path ...]
on run argv
	set shareFiles to {}
	repeat with i from 2 to (count of argv)
		set end of shareFiles to POSIX file (item i of argv)
	end repeat
	tell application "UTM"
		update registry (virtual machine id (item 1 of argv)) with shareFiles
	end tell
end run
