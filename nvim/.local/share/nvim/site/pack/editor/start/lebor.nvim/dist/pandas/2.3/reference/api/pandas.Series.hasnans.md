[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.hasnans

# pandas.Series.hasnans

## `property Series.hasnans`

Return True if there are any NaNs.

Enables various performance speedups.

**Returns:**

**bool**

**Examples**

```python
>>> s = pd.Series([1, 2, 3, None])
>>> s
0    1.0
1    2.0
2    3.0
3    NaN
dtype: float64
>>> s.hasnans
True
```
