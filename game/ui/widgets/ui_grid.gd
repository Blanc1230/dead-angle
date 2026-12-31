class_name UiGrid
extends Container
## Twelve-column row. Children are placed with place(child, first_column, columns) and share exact gutters.
var columns := 12
var gutter := float(UiStyle.GUTTER)
var stretch := false                 ## children fill the height

func place(c: Control, first: int, span: int) -> Control:
	c.set_meta(&"col", first); c.set_meta(&"span", span); add_child(c); return c

func column_x(i: int) -> float: return i * (_col() + gutter)
func span_width(n: int) -> float: return n * _col() + (n - 1) * gutter
func _col() -> float: return (size.x - gutter * (columns - 1)) / columns

func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN: return
	for c in get_children():
		var n := c as Control
		if n == null or n.is_set_as_top_level(): continue
		var x := roundf(column_x(n.get_meta(&"col", 0))); var w := roundf(span_width(n.get_meta(&"span", columns)))
		fit_child_in_rect(n, Rect2(x, 0, w, size.y if stretch or n.size_flags_vertical & Control.SIZE_EXPAND_FILL else n.get_combined_minimum_size().y))
	update_minimum_size()

func _get_minimum_size() -> Vector2:
	var h := 0.0
	for c in get_children():
		if c is Control and (c as Control).visible: h = maxf(h, (c as Control).get_combined_minimum_size().y)
	return Vector2(0, h)
