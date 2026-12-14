[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.style

# pandas.DataFrame.style

## `property DataFrame.style`

Returns a Styler object.

Contains methods for building a styled HTML representation of the DataFrame.

> **See also**
>
> **[`io.formats.style.Styler`](pandas.io.formats.style.Styler.md#pandas.io.formats.style.Styler)**
>
> Helps style a DataFrame or Series according to the data with HTML and CSS.

**Examples**

```python
>>> df = pd.DataFrame({'A': [1, 2, 3]})
>>> df.style
```

Please see [Table Visualization](../../user_guide/style.md) for more examples.
