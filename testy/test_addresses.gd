extends TestCase


func test_private_ipv4_only() -> void:
	eq(Addresses.usable(PackedStringArray(["127.0.0.1", "169.254.3.3", "fe80::1",
			"192.168.1.20", "10.8.0.2", "172.20.0.1", "172.32.0.1", "8.8.8.8"])),
			["192.168.1.20", "10.8.0.2", "172.20.0.1"])
