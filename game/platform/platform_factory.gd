class_name PlatformFactory
extends RefCounted

## Instantiates the matching platform adapter for Windows, Linux, macOS, Android, or iOS.

const WindowsAdapter = preload("res://platform/windows/windows_platform_adapter.gd")
const LinuxAdapter = preload("res://platform/linux/linux_platform_adapter.gd")
const MacosAdapter = preload("res://platform/macos/macos_platform_adapter.gd")
const AndroidAdapter = preload("res://platform/android/android_platform_adapter.gd")
const IosAdapter = preload("res://platform/ios/ios_platform_adapter.gd")


static func create_for_os(os_name: String = OS.get_name()) -> PlatformAdapterBase:
	match os_name.to_lower():
		"windows":
			return WindowsAdapter.new()
		"linux", "freebsd", "netbsd", "openbsd", "bsd":
			return LinuxAdapter.new()
		"macos", "osx":
			return MacosAdapter.new()
		"android":
			return AndroidAdapter.new()
		"ios":
			return IosAdapter.new()
		_:
			push_warning("PlatformFactory: Unknown OS '%s', defaulting to Linux desktop contract" % os_name)
			return LinuxAdapter.new()
