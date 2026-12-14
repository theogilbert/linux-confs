[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.utcfromtimestamp

# pandas.Timestamp.utcfromtimestamp

## `classmethod Timestamp.utcfromtimestamp(ts)`

Construct a timezone-aware UTC datetime from a POSIX timestamp.

**Notes**

Timestamp.utcfromtimestamp behavior differs from datetime.utcfromtimestamp in returning a timezone-aware object.

**Examples**

```python
>>> pd.Timestamp.utcfromtimestamp(1584199972)
Timestamp('2020-03-14 15:32:52+0000', tz='UTC')
```
