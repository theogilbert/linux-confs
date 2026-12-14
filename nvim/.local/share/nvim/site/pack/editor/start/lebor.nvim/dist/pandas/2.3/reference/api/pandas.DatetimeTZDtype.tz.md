[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » [pandas.DatetimeTZDtype](pandas.DatetimeTZDtype.md) » pandas.DatetimeTZDtype.tz

# pandas.DatetimeTZDtype.tz

## `property DatetimeTZDtype.tz`

The timezone.

**Examples**

```python
>>> from zoneinfo import ZoneInfo
>>> dtype = pd.DatetimeTZDtype(tz=ZoneInfo('America/Los_Angeles'))
>>> dtype.tz
zoneinfo.ZoneInfo(key='America/Los_Angeles')
```
