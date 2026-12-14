[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Style](../style.md) » pandas.io.formats.style.Styler

# pandas.io.formats.style.Styler

## `class pandas.io.formats.style.Styler(data, precision=None, table_styles=None, uuid=None, caption=None, table_attributes=None, cell_ids=True, na_rep=None, uuid_len=5, decimal=None, thousands=None, escape=None, formatter=None)`

Helps style a DataFrame or Series according to the data with HTML and CSS.

**Parameters:**

**data** : Series or DataFrame

Data to be styled - either a Series or DataFrame.

**precision** : int, optional

Precision to round floats to. If not given defaults to `pandas.options.styler.format.precision`.

*Changed in version 1.4.0.*

**table_styles** : list-like, default None

List of {selector: (attr, value)} dicts; see Notes.

**uuid** : str, default None

A unique identifier to avoid CSS collisions; generated automatically.

**caption** : str, tuple, default None

String caption to attach to the table. Tuple only used for LaTeX dual captions.

**table_attributes** : str, default None

Items that show up in the opening `<table>` tag in addition to automatic (by default) id.

**cell_ids** : bool, default True

If True, each cell will have an `id` attribute in their HTML tag. The `id` takes the form `T_<uuid>_row<num_row>_col<num_col>` where `<uuid>` is the unique identifier, `<num_row>` is the row number and `<num_col>` is the column number.

**na_rep** : str, optional

Representation for missing values. If `na_rep` is None, no special formatting is applied, and falls back to `pandas.options.styler.format.na_rep`.

**uuid_len** : int, default 5

If `uuid` is not specified, the length of the `uuid` to randomly generate expressed in hex characters, in range \[0, 32\].

**decimal** : str, optional

Character used as decimal separator for floats, complex and integers. If not given uses `pandas.options.styler.format.decimal`.

*Added in version 1.3.0.*

**thousands** : str, optional, default None

Character used as thousands separator for floats, complex and integers. If not given uses `pandas.options.styler.format.thousands`.

*Added in version 1.3.0.*

**escape** : str, optional

Use ‘html’ to replace the characters `&`, `<`, `>`, `'`, and `"` in cell display string with HTML-safe sequences. Use ‘latex’ to replace the characters `&`, `%`, `$`, `#`, `_`, `{`, `}`, `~`, `^`, and `\` in the cell display string with LaTeX-safe sequences. Use ‘latex-math’ to replace the characters the same way as in ‘latex’ mode, except for math substrings, which either are surrounded by two characters `$` or start with the character `\(` and end with `\)`. If not given uses `pandas.options.styler.format.escape`.

*Added in version 1.3.0.*

**formatter** : str, callable, dict, optional

Object to define how values are displayed. See `Styler.format`. If not given uses `pandas.options.styler.format.formatter`.

*Added in version 1.4.0.*

**Attributes**

| **env** | (Jinja2 jinja2.Environment) |
| --- | --- |
| **template_html** | (Jinja2 Template) |
| **template_html_table** | (Jinja2 Template) |
| **template_html_style** | (Jinja2 Template) |
| **template_latex** | (Jinja2 Template) |
| **loader** | (Jinja2 Loader) |

> **See also**
>
> **`DataFrame.style`**
>
> Return a Styler object containing methods for building a styled HTML representation for the DataFrame.

**Notes**

Most styling will be done by passing style functions into `Styler.apply` or `Styler.map`. Style functions should return values with strings containing CSS `'attr: value'` that will be applied to the indicated cells.

If using in the Jupyter notebook, Styler has defined a `_repr_html_` to automatically render itself. Otherwise call Styler.to_html to get the generated HTML.

CSS classes are attached to the generated HTML

- Index and Column names include `index_name` and `level<k>` where *k* is its level in a MultiIndex
- Index label cells include
  - `row_heading`
  - `row<n>` where *n* is the numeric position of the row
  - `level<k>` where *k* is the level in a MultiIndex
- Column label cells include \* `col_heading` \* `col<n>` where *n* is the numeric position of the column \* `level<k>` where *k* is the level in a MultiIndex
- Blank cells include `blank`
- Data cells include `data`
- Trimmed cells include `col_trim` or `row_trim`.

Any, or all, or these classes can be renamed by using the `css_class_names` argument in `Styler.set_table_classes`, giving a value such as *{“row”: “MY_ROW_CLASS”, “col_trim”: “”, “row_trim”: “”}*.

**Examples**

```python
>>> df = pd.DataFrame([[1.0, 2.0, 3.0], [4, 5, 6]], index=['a', 'b'],
...                   columns=['A', 'B', 'C'])
>>> pd.io.formats.style.Styler(df, precision=2,
...                            caption="My table")
```

Please see: [Table Visualization](../../user_guide/style.md) for more examples.

**Attributes**

| [`env`](pandas.io.formats.style.Styler.env.md#pandas.io.formats.style.Styler.env) |  |
| --- | --- |
| [`loader`](pandas.io.formats.style.Styler.loader.md#pandas.io.formats.style.Styler.loader) |  |
| [`template_html`](pandas.io.formats.style.Styler.template_html.md#pandas.io.formats.style.Styler.template_html) |  |
| [`template_html_style`](pandas.io.formats.style.Styler.template_html_style.md#pandas.io.formats.style.Styler.template_html_style) |  |
| [`template_html_table`](pandas.io.formats.style.Styler.template_html_table.md#pandas.io.formats.style.Styler.template_html_table) |  |
| [`template_latex`](pandas.io.formats.style.Styler.template_latex.md#pandas.io.formats.style.Styler.template_latex) |  |
| [`template_string`](pandas.io.formats.style.Styler.template_string.md#pandas.io.formats.style.Styler.template_string) |  |

**Methods**

| [`apply`](pandas.io.formats.style.Styler.apply.md#pandas.io.formats.style.Styler.apply)(func\[, axis, subset\]) | Apply a CSS-styling function column-wise, row-wise, or table-wise. |
| --- | --- |
| [`apply_index`](pandas.io.formats.style.Styler.apply_index.md#pandas.io.formats.style.Styler.apply_index)(func\[, axis, level\]) | Apply a CSS-styling function to the index or column headers, level-wise. |
| `applymap`(func\[, subset\]) | (DEPRECATED) Apply a CSS-styling function elementwise. |
| `applymap_index`(func\[, axis, level\]) | (DEPRECATED) Apply a CSS-styling function to the index or column headers, elementwise. |
| [`background_gradient`](pandas.io.formats.style.Styler.background_gradient.md#pandas.io.formats.style.Styler.background_gradient)(\[cmap, low, high, axis, ...\]) | Color the background in a gradient style. |
| [`bar`](pandas.io.formats.style.Styler.bar.md#pandas.io.formats.style.Styler.bar)(\[subset, axis, color, cmap, width, ...\]) | Draw bar chart in the cell backgrounds. |
| [`clear`](pandas.io.formats.style.Styler.clear.md#pandas.io.formats.style.Styler.clear)() | Reset the `Styler`, removing any previously applied styles. |
| [`concat`](pandas.io.formats.style.Styler.concat.md#pandas.io.formats.style.Styler.concat)(other) | Append another Styler to combine the output into a single table. |
| [`export`](pandas.io.formats.style.Styler.export.md#pandas.io.formats.style.Styler.export)() | Export the styles applied to the current Styler. |
| [`format`](pandas.io.formats.style.Styler.format.md#pandas.io.formats.style.Styler.format)(\[formatter, subset, na_rep, ...\]) | Format the text display value of cells. |
| [`format_index`](pandas.io.formats.style.Styler.format_index.md#pandas.io.formats.style.Styler.format_index)(\[formatter, axis, level, ...\]) | Format the text display value of index labels or column headers. |
| [`from_custom_template`](pandas.io.formats.style.Styler.from_custom_template.md#pandas.io.formats.style.Styler.from_custom_template)(searchpath\[, ...\]) | Factory function for creating a subclass of `Styler`. |
| [`hide`](pandas.io.formats.style.Styler.hide.md#pandas.io.formats.style.Styler.hide)(\[subset, axis, level, names\]) | Hide the entire index / column headers, or specific rows / columns from display. |
| [`highlight_between`](pandas.io.formats.style.Styler.highlight_between.md#pandas.io.formats.style.Styler.highlight_between)(\[subset, color, axis, ...\]) | Highlight a defined range with a style. |
| [`highlight_max`](pandas.io.formats.style.Styler.highlight_max.md#pandas.io.formats.style.Styler.highlight_max)(\[subset, color, axis, props\]) | Highlight the maximum with a style. |
| [`highlight_min`](pandas.io.formats.style.Styler.highlight_min.md#pandas.io.formats.style.Styler.highlight_min)(\[subset, color, axis, props\]) | Highlight the minimum with a style. |
| [`highlight_null`](pandas.io.formats.style.Styler.highlight_null.md#pandas.io.formats.style.Styler.highlight_null)(\[color, subset, props\]) | Highlight missing values with a style. |
| [`highlight_quantile`](pandas.io.formats.style.Styler.highlight_quantile.md#pandas.io.formats.style.Styler.highlight_quantile)(\[subset, color, axis, ...\]) | Highlight values defined by a quantile with a style. |
| [`map`](pandas.io.formats.style.Styler.map.md#pandas.io.formats.style.Styler.map)(func\[, subset\]) | Apply a CSS-styling function elementwise. |
| [`map_index`](pandas.io.formats.style.Styler.map_index.md#pandas.io.formats.style.Styler.map_index)(func\[, axis, level\]) | Apply a CSS-styling function to the index or column headers, elementwise. |
| [`pipe`](pandas.io.formats.style.Styler.pipe.md#pandas.io.formats.style.Styler.pipe)(func, \*args, \*\*kwargs) | Apply `func(self, *args, **kwargs)`, and return the result. |
| [`relabel_index`](pandas.io.formats.style.Styler.relabel_index.md#pandas.io.formats.style.Styler.relabel_index)(labels\[, axis, level\]) | Relabel the index, or column header, keys to display a set of specified values. |
| [`set_caption`](pandas.io.formats.style.Styler.set_caption.md#pandas.io.formats.style.Styler.set_caption)(caption) | Set the text added to a `<caption>` HTML element. |
| [`set_properties`](pandas.io.formats.style.Styler.set_properties.md#pandas.io.formats.style.Styler.set_properties)(\[subset\]) | Set defined CSS-properties to each `<td>` HTML element for the given subset. |
| [`set_sticky`](pandas.io.formats.style.Styler.set_sticky.md#pandas.io.formats.style.Styler.set_sticky)(\[axis, pixel_size, levels\]) | Add CSS to permanently display the index or column headers in a scrolling frame. |
| [`set_table_attributes`](pandas.io.formats.style.Styler.set_table_attributes.md#pandas.io.formats.style.Styler.set_table_attributes)(attributes) | Set the table attributes added to the `<table>` HTML element. |
| [`set_table_styles`](pandas.io.formats.style.Styler.set_table_styles.md#pandas.io.formats.style.Styler.set_table_styles)(\[table_styles, axis, ...\]) | Set the table styles included within the `<style>` HTML element. |
| [`set_td_classes`](pandas.io.formats.style.Styler.set_td_classes.md#pandas.io.formats.style.Styler.set_td_classes)(classes) | Set the `class` attribute of `<td>` HTML elements. |
| [`set_tooltips`](pandas.io.formats.style.Styler.set_tooltips.md#pandas.io.formats.style.Styler.set_tooltips)(ttips\[, props, css_class\]) | Set the DataFrame of strings on `Styler` generating `:hover` tooltips. |
| [`set_uuid`](pandas.io.formats.style.Styler.set_uuid.md#pandas.io.formats.style.Styler.set_uuid)(uuid) | Set the uuid applied to `id` attributes of HTML elements. |
| [`text_gradient`](pandas.io.formats.style.Styler.text_gradient.md#pandas.io.formats.style.Styler.text_gradient)(\[cmap, low, high, axis, ...\]) | Color the text in a gradient style. |
| [`to_excel`](pandas.io.formats.style.Styler.to_excel.md#pandas.io.formats.style.Styler.to_excel)(excel_writer\[, sheet_name, na_rep, ...\]) | Write Styler to an Excel sheet. |
| [`to_html`](pandas.io.formats.style.Styler.to_html.md#pandas.io.formats.style.Styler.to_html)(\[buf, table_uuid, table_attributes, ...\]) | Write Styler to a file, buffer or string in HTML-CSS format. |
| [`to_latex`](pandas.io.formats.style.Styler.to_latex.md#pandas.io.formats.style.Styler.to_latex)(\[buf, column_format, position, ...\]) | Write Styler to a file, buffer or string in LaTeX format. |
| [`to_string`](pandas.io.formats.style.Styler.to_string.md#pandas.io.formats.style.Styler.to_string)(\[buf, encoding, sparse_index, ...\]) | Write Styler to a file, buffer or string in text format. |
| [`use`](pandas.io.formats.style.Styler.use.md#pandas.io.formats.style.Styler.use)(styles) | Set the styles on the current Styler. |
