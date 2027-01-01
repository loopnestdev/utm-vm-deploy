-- export_vm.applescript:
--   - Copies a stopped VM's .utm bundle to a path
--   - UTM replaces whatever is at the path, so the caller must check that it is free
--   - Args: uuid destination_path
on run argv
	set destination to POSIX file (item 2 of argv)
	tell application "UTM" to export (virtual machine id (item 1 of argv)) to destination
end run
