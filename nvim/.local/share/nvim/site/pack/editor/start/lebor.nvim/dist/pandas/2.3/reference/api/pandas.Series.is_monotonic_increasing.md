[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.is_monotonic_increasing

# pandas.Series.is_monotonic_increasing

## `property Series.is_monotonic_increasing`

Return boolean if values in the object are monotonically increasing.

**Returns:**

**bool**

**Examples**

```python
>>> s = pd.Series([1, 2, 2])
>>> s.is_monotonic_increasing
True
```

```python
>>> s = pd.Series([3, 2, 1])
>>> s.is_monotonic_increasing
False
```
