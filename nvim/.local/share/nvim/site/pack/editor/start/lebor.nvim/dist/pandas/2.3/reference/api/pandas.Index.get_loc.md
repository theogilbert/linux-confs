[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.get_loc

# pandas.Index.get_loc

## `Index.get_loc(key)`

Get integer location, slice or boolean mask for requested label.

**Parameters:**

**key** : label

**Returns:**

**int if unique index, slice if monotonic index, else mask**

**Examples**

```python
>>> unique_index = pd.Index(list('abc'))
>>> unique_index.get_loc('b')
1
```

```python
>>> monotonic_index = pd.Index(list('abbc'))
>>> monotonic_index.get_loc('b')
slice(1, 3, None)
```

```python
>>> non_monotonic_index = pd.Index(list('abcb'))
>>> non_monotonic_index.get_loc('b')
array([False,  True, False,  True])
```
