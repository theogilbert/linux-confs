[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.item

# pandas.Index.item

## `Index.item()`

Return the first element of the underlying data as a Python scalar.

**Returns:**

**scalar**

The first element of Series or Index.

**Raises:**

**ValueError**

If the data is not length = 1.

**Examples**

```python
>>> s = pd.Series([1])
>>> s.item()
1
```

For an index:

```python
>>> s = pd.Series([1], index=['a'])
>>> s.index.item()
'a'
```
