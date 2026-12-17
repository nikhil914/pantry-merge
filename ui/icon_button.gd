class_name IconButton
extends Button
## Square 48 dp button that draws one icon. Its accessible name is set by Ui.icon_button.

var icon_name: String = ""
var tint_role: String = "ink"


func _init() -> void:
	custom_minimum_size = Vector2(Tokens.TARGET, Tokens.TARGET)
	theme_type_variation = "SecondaryButton"
	focus_mode = Control.FOCUS_ALL


func _draw() -> void:
	UiIcons.draw(self, icon_name, size * 0.5, minf(size.x, size.y) * 0.5, Tokens.col(tint_role))
