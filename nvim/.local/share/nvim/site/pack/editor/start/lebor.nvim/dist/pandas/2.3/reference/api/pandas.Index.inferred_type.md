[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.inferred_type

# pandas.Index.inferred_type

## `Index.inferred_type`

Return a string of the type inferred from the values.

**Examples**

```python
>>> idx = pd.Index([1, 2, 3])
>>> idx
Index([1, 2, 3], dtype='int64')
>>> idx.inferred_type
'integer'
```
