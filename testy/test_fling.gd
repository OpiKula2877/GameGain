extends TestCase


func test_fling() -> void:
	ok(FlingArea.is_fling(Vector2(10, -200), 0.2), "nahoru")
	ok(not FlingArea.is_fling(Vector2(0, 200), 0.2), "dolů ne")
	ok(not FlingArea.is_fling(Vector2(0, -200), 0.9), "pomalu ne")
	ok(not FlingArea.is_fling(Vector2(0, -80), 0.2), "krátký ne")
	ok(not FlingArea.is_fling(Vector2(-300, -130), 0.2), "do strany ne")
