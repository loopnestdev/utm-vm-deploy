-- import_vm.applescript:
--   - Copies a .utm bundle into UTM's default storage and prints the UUID of the new VM
--   - Args: source_path
on run argv
	set bundle to POSIX file (item 1 of argv)
	tell application "UTM"
		set newVM to import new virtual machine from bundle
		return id of newVM
	end tell
end run
