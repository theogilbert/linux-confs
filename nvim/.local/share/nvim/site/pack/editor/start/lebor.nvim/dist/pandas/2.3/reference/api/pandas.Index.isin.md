[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.isin

# pandas.Index.isin

## `Index.isin(values, level=None)`

Return a boolean array where the index values are in *values*.

Compute boolean array of whether each index value is found in the passed set of values. The length of the returned boolean array matches the length of the index.

**Parameters:**

**values** : set or list-like

Sought values.

**level** : str or int, optional

Name or position of the index level to use (if the index is a *MultiIndex*).

**Returns:**

**np.ndarray\[bool\]**

NumPy array of boolean values.

> **See also**
>
> **[`Series.isin`](pandas.Series.isin.md#pandas.Series.isin)**
>
> Same for Series.
>
> **[`DataFrame.isin`](pandas.DataFrame.isin.md#pandas.DataFrame.isin)**
>
> Same method for DataFrames.

**Notes**

In the case of *MultiIndex* you must either specify *values* as a list-like object containing tuples that are the same length as the number of levels, or specify *level*. Otherwise it will raise a `ValueError`.

If *level* is specified:

- if it is the name of one *and only one* index level, use that level;
- otherwise it should be a number indicating level position.

**Examples**

```python
>>> idx = pd.Index([1,2,3])
>>> idx
Index([1, 2, 3], dtype='int64')
```

Check whether each index value in a list of values.

```python
>>> idx.isin([1, 4])
array([ True, False, False])
```

```python
>>> midx = pd.MultiIndex.from_arrays([[1,2,3],
...                                  ['red', 'blue', 'green']],
...                                  names=('number', 'color'))
>>> midx
MultiIndex([(1,   'red'),
            (2,  'blue'),
            (3, 'green')],
           names=['number', 'color'])
```

Check whether the strings in the ‘color’ level of the MultiIndex are in a list of colors.

```python
>>> midx.isin(['red', 'orange', 'yellow'], level='color')
array([ True, False, False])
```

To check across the levels of a MultiIndex, pass a list of tuples:

```python
>>> midx.isin([(1, 'red'), (3, 'red')])
array([ True, False, False])
```
