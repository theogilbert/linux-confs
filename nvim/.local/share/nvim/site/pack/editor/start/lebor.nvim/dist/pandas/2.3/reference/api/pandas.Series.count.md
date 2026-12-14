[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.count

# pandas.Series.count

## `Series.count()`

Return number of non-NA/null observations in the Series.

**Returns:**

**int**

Number of non-null values in the Series.

> **See also**
>
> **[`DataFrame.count`](pandas.DataFrame.count.md#pandas.DataFrame.count)**
>
> Count non-NA cells for each column or row.

**Examples**

```python
>>> s = pd.Series([0.0, 1.0, np.nan])
>>> s.count()
2
```
