[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.\_\_iter\_\_

# pandas.Series.\_\_iter\_\_

## `Series.__iter__()`

Return an iterator of the values.

These are each a scalar type, which is a Python scalar (for str, int, float) or a pandas scalar (for Timestamp/Timedelta/Interval/Period)

**Returns:**

**iterator**

**Examples**

```python
>>> s = pd.Series([1, 2, 3])
>>> for x in s:
...     print(x)
1
2
3
```
