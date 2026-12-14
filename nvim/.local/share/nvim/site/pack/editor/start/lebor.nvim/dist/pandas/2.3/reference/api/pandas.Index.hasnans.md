[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.hasnans

# pandas.Index.hasnans

## `Index.hasnans`

Return True if there are any NaNs.

Enables various performance speedups.

**Returns:**

**bool**

**Examples**

```python
>>> s = pd.Series([1, 2, 3], index=['a', 'b', None])
>>> s
a    1
b    2
None 3
dtype: int64
>>> s.index.hasnans
True
```
