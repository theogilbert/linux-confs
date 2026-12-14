[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timedelta.total_seconds

# pandas.Timedelta.total_seconds

## `Timedelta.total_seconds()`

Total seconds in the duration.

**Examples**

```python
>>> td = pd.Timedelta('1min')
>>> td
Timedelta('0 days 00:01:00')
>>> td.total_seconds()
60.0
```
