extends TestCase


func test_role() -> void:
	eq(Main.role_for(true, []), "ovladac")
	eq(Main.role_for(false, []), "herna")
	eq(Main.role_for(false, ["--ovladac"]), "ovladac")
	eq(Main.role_for(false, ["--ovladac", "--profil=A"]), "ovladac")


func test_option() -> void:
	eq(Main.option(["--ovladac", "--profil=A"], "profil", "x"), "A")
	eq(Main.option([], "profil", "x"), "x")
