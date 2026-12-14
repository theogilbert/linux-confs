[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Style](../style.md) » pandas.io.formats.style.Styler.clear

# pandas.io.formats.style.Styler.clear

## `Styler.clear()`

Reset the `Styler`, removing any previously applied styles.

Returns None.

**Examples**

```python
>>> df = pd.DataFrame({'A': [1, 2], 'B': [3, np.nan]})
```

After any added style:

```python
>>> df.style.highlight_null(color='yellow')
```

Remove it with:

```python
>>> df.style.clear()
```

Please see: [Table Visualization](../../user_guide/style.md) for more examples.
