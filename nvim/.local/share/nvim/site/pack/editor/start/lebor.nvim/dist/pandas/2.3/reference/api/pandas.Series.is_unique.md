[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.is_unique

# pandas.Series.is_unique

## `property Series.is_unique`

Return boolean if values in the object are unique.

**Returns:**

**bool**

**Examples**

```python
>>> s = pd.Series([1, 2, 3])
>>> s.is_unique
True
```

```python
>>> s = pd.Series([1, 2, 3, 1])
>>> s.is_unique
False
```
