[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » Style

# Style

`Styler` objects are returned by [`pandas.DataFrame.style`](api/pandas.DataFrame.style.md#pandas.DataFrame.style).

## Styler constructor

| [`Styler`](api/pandas.io.formats.style.Styler.md#pandas.io.formats.style.Styler)(data\[, precision, table_styles, ...\]) | Helps style a DataFrame or Series according to the data with HTML and CSS. |
| --- | --- |
| [`Styler.from_custom_template`](api/pandas.io.formats.style.Styler.from_custom_template.md#pandas.io.formats.style.Styler.from_custom_template)(searchpath\[, ...\]) | Factory function for creating a subclass of `Styler`. |

## Styler properties

| [`Styler.env`](api/pandas.io.formats.style.Styler.env.md#pandas.io.formats.style.Styler.env) |  |
| --- | --- |
| [`Styler.template_html`](api/pandas.io.formats.style.Styler.template_html.md#pandas.io.formats.style.Styler.template_html) |  |
| [`Styler.template_html_style`](api/pandas.io.formats.style.Styler.template_html_style.md#pandas.io.formats.style.Styler.template_html_style) |  |
| [`Styler.template_html_table`](api/pandas.io.formats.style.Styler.template_html_table.md#pandas.io.formats.style.Styler.template_html_table) |  |
| [`Styler.template_latex`](api/pandas.io.formats.style.Styler.template_latex.md#pandas.io.formats.style.Styler.template_latex) |  |
| [`Styler.template_string`](api/pandas.io.formats.style.Styler.template_string.md#pandas.io.formats.style.Styler.template_string) |  |
| [`Styler.loader`](api/pandas.io.formats.style.Styler.loader.md#pandas.io.formats.style.Styler.loader) |  |

## Style application

| [`Styler.apply`](api/pandas.io.formats.style.Styler.apply.md#pandas.io.formats.style.Styler.apply)(func\[, axis, subset\]) | Apply a CSS-styling function column-wise, row-wise, or table-wise. |
| --- | --- |
| [`Styler.map`](api/pandas.io.formats.style.Styler.map.md#pandas.io.formats.style.Styler.map)(func\[, subset\]) | Apply a CSS-styling function elementwise. |
| [`Styler.apply_index`](api/pandas.io.formats.style.Styler.apply_index.md#pandas.io.formats.style.Styler.apply_index)(func\[, axis, level\]) | Apply a CSS-styling function to the index or column headers, level-wise. |
| [`Styler.map_index`](api/pandas.io.formats.style.Styler.map_index.md#pandas.io.formats.style.Styler.map_index)(func\[, axis, level\]) | Apply a CSS-styling function to the index or column headers, elementwise. |
| [`Styler.format`](api/pandas.io.formats.style.Styler.format.md#pandas.io.formats.style.Styler.format)(\[formatter, subset, na_rep, ...\]) | Format the text display value of cells. |
| [`Styler.format_index`](api/pandas.io.formats.style.Styler.format_index.md#pandas.io.formats.style.Styler.format_index)(\[formatter, axis, ...\]) | Format the text display value of index labels or column headers. |
| [`Styler.relabel_index`](api/pandas.io.formats.style.Styler.relabel_index.md#pandas.io.formats.style.Styler.relabel_index)(labels\[, axis, level\]) | Relabel the index, or column header, keys to display a set of specified values. |
| [`Styler.hide`](api/pandas.io.formats.style.Styler.hide.md#pandas.io.formats.style.Styler.hide)(\[subset, axis, level, names\]) | Hide the entire index / column headers, or specific rows / columns from display. |
| [`Styler.concat`](api/pandas.io.formats.style.Styler.concat.md#pandas.io.formats.style.Styler.concat)(other) | Append another Styler to combine the output into a single table. |
| [`Styler.set_td_classes`](api/pandas.io.formats.style.Styler.set_td_classes.md#pandas.io.formats.style.Styler.set_td_classes)(classes) | Set the `class` attribute of `<td>` HTML elements. |
| [`Styler.set_table_styles`](api/pandas.io.formats.style.Styler.set_table_styles.md#pandas.io.formats.style.Styler.set_table_styles)(\[table_styles, ...\]) | Set the table styles included within the `<style>` HTML element. |
| [`Styler.set_table_attributes`](api/pandas.io.formats.style.Styler.set_table_attributes.md#pandas.io.formats.style.Styler.set_table_attributes)(attributes) | Set the table attributes added to the `<table>` HTML element. |
| [`Styler.set_tooltips`](api/pandas.io.formats.style.Styler.set_tooltips.md#pandas.io.formats.style.Styler.set_tooltips)(ttips\[, props, css_class\]) | Set the DataFrame of strings on `Styler` generating `:hover` tooltips. |
| [`Styler.set_caption`](api/pandas.io.formats.style.Styler.set_caption.md#pandas.io.formats.style.Styler.set_caption)(caption) | Set the text added to a `<caption>` HTML element. |
| [`Styler.set_sticky`](api/pandas.io.formats.style.Styler.set_sticky.md#pandas.io.formats.style.Styler.set_sticky)(\[axis, pixel_size, levels\]) | Add CSS to permanently display the index or column headers in a scrolling frame. |
| [`Styler.set_properties`](api/pandas.io.formats.style.Styler.set_properties.md#pandas.io.formats.style.Styler.set_properties)(\[subset\]) | Set defined CSS-properties to each `<td>` HTML element for the given subset. |
| [`Styler.set_uuid`](api/pandas.io.formats.style.Styler.set_uuid.md#pandas.io.formats.style.Styler.set_uuid)(uuid) | Set the uuid applied to `id` attributes of HTML elements. |
| [`Styler.clear`](api/pandas.io.formats.style.Styler.clear.md#pandas.io.formats.style.Styler.clear)() | Reset the `Styler`, removing any previously applied styles. |
| [`Styler.pipe`](api/pandas.io.formats.style.Styler.pipe.md#pandas.io.formats.style.Styler.pipe)(func, \*args, \*\*kwargs) | Apply `func(self, *args, **kwargs)`, and return the result. |

## Builtin styles

| [`Styler.highlight_null`](api/pandas.io.formats.style.Styler.highlight_null.md#pandas.io.formats.style.Styler.highlight_null)(\[color, subset, props\]) | Highlight missing values with a style. |
| --- | --- |
| [`Styler.highlight_max`](api/pandas.io.formats.style.Styler.highlight_max.md#pandas.io.formats.style.Styler.highlight_max)(\[subset, color, axis, ...\]) | Highlight the maximum with a style. |
| [`Styler.highlight_min`](api/pandas.io.formats.style.Styler.highlight_min.md#pandas.io.formats.style.Styler.highlight_min)(\[subset, color, axis, ...\]) | Highlight the minimum with a style. |
| [`Styler.highlight_between`](api/pandas.io.formats.style.Styler.highlight_between.md#pandas.io.formats.style.Styler.highlight_between)(\[subset, color, ...\]) | Highlight a defined range with a style. |
| [`Styler.highlight_quantile`](api/pandas.io.formats.style.Styler.highlight_quantile.md#pandas.io.formats.style.Styler.highlight_quantile)(\[subset, color, ...\]) | Highlight values defined by a quantile with a style. |
| [`Styler.background_gradient`](api/pandas.io.formats.style.Styler.background_gradient.md#pandas.io.formats.style.Styler.background_gradient)(\[cmap, low, ...\]) | Color the background in a gradient style. |
| [`Styler.text_gradient`](api/pandas.io.formats.style.Styler.text_gradient.md#pandas.io.formats.style.Styler.text_gradient)(\[cmap, low, high, ...\]) | Color the text in a gradient style. |
| [`Styler.bar`](api/pandas.io.formats.style.Styler.bar.md#pandas.io.formats.style.Styler.bar)(\[subset, axis, color, cmap, ...\]) | Draw bar chart in the cell backgrounds. |

## Style export and import

| [`Styler.to_html`](api/pandas.io.formats.style.Styler.to_html.md#pandas.io.formats.style.Styler.to_html)(\[buf, table_uuid, ...\]) | Write Styler to a file, buffer or string in HTML-CSS format. |
| --- | --- |
| [`Styler.to_latex`](api/pandas.io.formats.style.Styler.to_latex.md#pandas.io.formats.style.Styler.to_latex)(\[buf, column_format, ...\]) | Write Styler to a file, buffer or string in LaTeX format. |
| [`Styler.to_excel`](api/pandas.io.formats.style.Styler.to_excel.md#pandas.io.formats.style.Styler.to_excel)(excel_writer\[, sheet_name, ...\]) | Write Styler to an Excel sheet. |
| [`Styler.to_string`](api/pandas.io.formats.style.Styler.to_string.md#pandas.io.formats.style.Styler.to_string)(\[buf, encoding, ...\]) | Write Styler to a file, buffer or string in text format. |
| [`Styler.export`](api/pandas.io.formats.style.Styler.export.md#pandas.io.formats.style.Styler.export)() | Export the styles applied to the current Styler. |
| [`Styler.use`](api/pandas.io.formats.style.Styler.use.md#pandas.io.formats.style.Styler.use)(styles) | Set the styles on the current Styler. |
