[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.MultiIndex](pandas.MultiIndex.md) » pandas.MultiIndex.drop

# pandas.MultiIndex.drop

## `MultiIndex.drop(codes, level=None, errors='raise')`

Make a new [`pandas.MultiIndex`](pandas.MultiIndex.md#pandas.MultiIndex) with the passed list of codes deleted.

**Parameters:**

**codes** : array-like

Must be a list of tuples when `level` is not specified.

**level** : int or level name, default None

**errors** : str, default ‘raise’

**Returns:**

**MultiIndex**

**Examples**

```python
>>> idx = pd.MultiIndex.from_product([(0, 1, 2), ('green', 'purple')],
...                                  names=["number", "color"])
>>> idx
MultiIndex([(0,  'green'),
            (0, 'purple'),
            (1,  'green'),
            (1, 'purple'),
            (2,  'green'),
            (2, 'purple')],
           names=['number', 'color'])
>>> idx.drop([(1, 'green'), (2, 'purple')])
MultiIndex([(0,  'green'),
            (0, 'purple'),
            (1, 'purple'),
            (2,  'green')],
           names=['number', 'color'])
```

We can also drop from a specific level.

```python
>>> idx.drop('green', level='color')
MultiIndex([(0, 'purple'),
            (1, 'purple'),
            (2, 'purple')],
           names=['number', 'color'])
```

```python
>>> idx.drop([1, 2], level=0)
MultiIndex([(0,  'green'),
            (0, 'purple')],
           names=['number', 'color'])
```
