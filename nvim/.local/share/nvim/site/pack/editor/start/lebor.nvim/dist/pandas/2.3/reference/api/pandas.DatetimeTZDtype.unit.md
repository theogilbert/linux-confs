[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » [pandas.DatetimeTZDtype](pandas.DatetimeTZDtype.md) » pandas.DatetimeTZDtype.unit

# pandas.DatetimeTZDtype.unit

## `property DatetimeTZDtype.unit`

The precision of the datetime data.

**Examples**

```python
>>> from zoneinfo import ZoneInfo
>>> dtype = pd.DatetimeTZDtype(tz=ZoneInfo('America/Los_Angeles'))
>>> dtype.unit
'ns'
```
