[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.nunique

# pandas.Index.nunique

## `Index.nunique(dropna=True)`

Return number of unique elements in the object.

Excludes NA values by default.

**Parameters:**

**dropna** : bool, default True

Don’t include NaN in the count.

**Returns:**

**int**

> **See also**
>
> **[`DataFrame.nunique`](pandas.DataFrame.nunique.md#pandas.DataFrame.nunique)**
>
> Method nunique for DataFrame.
>
> **[`Series.count`](pandas.Series.count.md#pandas.Series.count)**
>
> Count non-NA/null observations in the Series.

**Examples**

```python
>>> s = pd.Series([1, 3, 5, 7, 7])
>>> s
0    1
1    3
2    5
3    7
4    7
dtype: int64
```

```python
>>> s.nunique()
4
```
