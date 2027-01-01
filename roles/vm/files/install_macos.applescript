-- install_macos.applescript:
--   - start: begins the macOS installation (erases the primary drive) and returns at once
--   - query: prints "done", or the percentage while it is still running; fails if the installation failed
--   - Args: uuid start|query
on run argv
	tell application "UTM"
		set vm to virtual machine id (item 1 of argv)
		if (item 2 of argv) is "start" then
			install vm
			return "started"
		end if
		set state to query install vm
		if installing of state then return ((round ((progress of state) * 100)) as text) & "%"
		return "done"
	end tell
end run
