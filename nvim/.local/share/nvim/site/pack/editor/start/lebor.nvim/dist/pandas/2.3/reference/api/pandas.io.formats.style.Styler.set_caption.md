[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Style](../style.md) » pandas.io.formats.style.Styler.set_caption

# pandas.io.formats.style.Styler.set_caption

## `Styler.set_caption(caption)`

Set the text added to a `<caption>` HTML element.

**Parameters:**

**caption** : str, tuple, list

For HTML output either the string input is used or the first element of the tuple. For LaTeX the string input provides a caption and the additional tuple input allows for full captions and short captions, in that order.

**Returns:**

**Styler**

**Examples**

```python
>>> df = pd.DataFrame({'A': [1, 2], 'B': [3, 4]})
>>> df.style.set_caption("test")
```

Please see: [Table Visualization](../../user_guide/style.md) for more examples.
