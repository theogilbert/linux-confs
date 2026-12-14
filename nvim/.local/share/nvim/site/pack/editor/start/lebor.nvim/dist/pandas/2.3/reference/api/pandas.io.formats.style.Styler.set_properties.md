[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Style](../style.md) » pandas.io.formats.style.Styler.set_properties

# pandas.io.formats.style.Styler.set_properties

## `Styler.set_properties(subset=None, **kwargs)`

Set defined CSS-properties to each `<td>` HTML element for the given subset.

**Parameters:**

**subset** : label, array-like, IndexSlice, optional

A valid 2d input to *DataFrame.loc\[\<subset>\]*, or, in the case of a 1d input or single key, to *DataFrame.loc\[:, \<subset>\]* where the columns are prioritised, to limit `data` to *before* applying the function.

**\*\*kwargs** : dict

A dictionary of property, value pairs to be set for each cell.

**Returns:**

**Styler**

**Notes**

This is a convenience methods which wraps the [`Styler.map()`](pandas.io.formats.style.Styler.map.md#pandas.io.formats.style.Styler.map) calling a function returning the CSS-properties independently of the data.

**Examples**

```python
>>> df = pd.DataFrame(np.random.randn(10, 4))
>>> df.style.set_properties(color="white", align="right")
>>> df.style.set_properties(**{'background-color': 'yellow'})
```

See [Table Visualization](../../user_guide/style.md) user guide for more details.
