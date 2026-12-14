[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.MultiIndex](pandas.MultiIndex.md) » pandas.MultiIndex.levshape

# pandas.MultiIndex.levshape

## `property MultiIndex.levshape`

A tuple with the length of each level.

**Examples**

```python
>>> mi = pd.MultiIndex.from_arrays([['a'], ['b'], ['c']])
>>> mi
MultiIndex([('a', 'b', 'c')],
           )
>>> mi.levshape
(1, 1, 1)
```
