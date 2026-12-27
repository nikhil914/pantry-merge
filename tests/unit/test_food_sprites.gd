extends GutTest

var ids: Array[String] = []


func before_all() -> void:
	for family: String in ItemArt.ART:
		for id: String in ItemArt.ART[family]:
			if FoodSprites.has(id):
				ids.append(id)


func test_pictures_are_square_and_see_through_at_the_edges() -> void:
	assert_gt(ids.size(), 0)
	for id: String in ids:
		assert_eq(FoodSprites.texture(id).get_size(), Vector2(256, 256), id)
		var used: Rect2 = FoodSprites.area(id)
		assert_true(Rect2(4, 4, 248, 248).encloses(used), "%s keeps an empty rim" % id)
		assert_gte(maxf(used.size.x, used.size.y), 230.0, "%s fills its picture" % id)


func test_every_food_and_the_crate_have_a_picture() -> void:
	for family: String in ItemArt.ART:
		for id: String in ItemArt.ART[family]:
			assert_true(FoodSprites.has(id), id)
	assert_true(FoodSprites.has("crate"))


func test_cutouts_stay_in_their_cell() -> void:
	for id: String in ids:
		var box: AABB = FoodSprites.cutout(id, PantryStage3D.PITCH, FoodSprites.board_foot(id, PantryStage3D.PITCH)).get_aabb()
		assert_true(maxf(absf(box.position.x), absf(box.end.x)) <= 0.45, "%s width" % id)
		assert_true(box.end.z <= 0.42 and box.position.z >= -0.45, "%s depth" % id)
		assert_true(box.end.y <= FoodMeshes.MAX_HEIGHT + 0.05, "%s height" % id)


func test_outline_picture_is_white() -> void:
	var img: Image = FoodSprites.flat(ids[0]).get_image()
	var c: Color = img.get_pixel(128, 128)
	assert_eq(Color(c, 1.0), Color.WHITE)


func test_missing_picture_falls_back() -> void:
	assert_false(FoodSprites.has("no_such_food"))
	assert_false(FoodSprites.has(""))
