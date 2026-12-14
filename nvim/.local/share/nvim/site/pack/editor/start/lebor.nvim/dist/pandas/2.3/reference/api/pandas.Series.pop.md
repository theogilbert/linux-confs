[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.pop

# pandas.Series.pop

## `Series.pop(item)`

Return item and drops from series. Raise KeyError if not found.

**Parameters:**

**item** : label

Index of the element that needs to be removed.

**Returns:**

**Value that is popped from series.**

**Examples**

```python
>>> ser = pd.Series([1, 2, 3])
```

```python
>>> ser.pop(0)
1
```

```python
>>> ser
1    2
2    3
dtype: int64
```
