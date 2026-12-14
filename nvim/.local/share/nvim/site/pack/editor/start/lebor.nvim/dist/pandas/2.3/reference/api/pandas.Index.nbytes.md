[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.nbytes

# pandas.Index.nbytes

## `property Index.nbytes`

Return the number of bytes in the underlying data.

**Examples**

For Series:

```python
>>> s = pd.Series(['Ant', 'Bear', 'Cow'])
>>> s
0     Ant
1    Bear
2     Cow
dtype: object
>>> s.nbytes
24
```

For Index:

```python
>>> idx = pd.Index([1, 2, 3])
>>> idx
Index([1, 2, 3], dtype='int64')
>>> idx.nbytes
24
```
