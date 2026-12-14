[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Style](../style.md) » pandas.io.formats.style.Styler.set_table_attributes

# pandas.io.formats.style.Styler.set_table_attributes

## `Styler.set_table_attributes(attributes)`

Set the table attributes added to the `<table>` HTML element.

These are items in addition to automatic (by default) `id` attribute.

**Parameters:**

**attributes** : str

**Returns:**

**Styler**

> **See also**
>
> **[`Styler.set_table_styles`](pandas.io.formats.style.Styler.set_table_styles.md#pandas.io.formats.style.Styler.set_table_styles)**
>
> Set the table styles included within the `<style>` HTML element.
>
> **[`Styler.set_td_classes`](pandas.io.formats.style.Styler.set_td_classes.md#pandas.io.formats.style.Styler.set_td_classes)**
>
> Set the DataFrame of strings added to the `class` attribute of `<td>` HTML elements.

**Examples**

```python
>>> df = pd.DataFrame(np.random.randn(10, 4))
>>> df.style.set_table_attributes('class="pure-table"')
# ... <table class="pure-table"> ...
```
