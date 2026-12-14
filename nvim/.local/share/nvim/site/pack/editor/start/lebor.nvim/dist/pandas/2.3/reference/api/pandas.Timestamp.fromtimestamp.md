[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.fromtimestamp

# pandas.Timestamp.fromtimestamp

## `classmethod Timestamp.fromtimestamp(ts)`

Transform timestamp\[, tz\] to tz’s local time from POSIX timestamp.

**Examples**

```python
>>> pd.Timestamp.fromtimestamp(1584199972)
Timestamp('2020-03-14 15:32:52')
```

Note that the output may change depending on your local time.
