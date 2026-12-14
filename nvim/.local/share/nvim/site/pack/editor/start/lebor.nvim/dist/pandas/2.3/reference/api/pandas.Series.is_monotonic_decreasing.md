[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.is_monotonic_decreasing

# pandas.Series.is_monotonic_decreasing

## `property Series.is_monotonic_decreasing`

Return boolean if values in the object are monotonically decreasing.

**Returns:**

**bool**

**Examples**

```python
>>> s = pd.Series([3, 2, 2, 1])
>>> s.is_monotonic_decreasing
True
```

```python
>>> s = pd.Series([1, 2, 3])
>>> s.is_monotonic_decreasing
False
```
