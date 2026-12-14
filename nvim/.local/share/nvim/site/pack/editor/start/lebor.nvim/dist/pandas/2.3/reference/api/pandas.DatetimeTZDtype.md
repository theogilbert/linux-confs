[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.DatetimeTZDtype

# pandas.DatetimeTZDtype

## `class pandas.DatetimeTZDtype(unit='ns', tz=None)`

An ExtensionDtype for timezone-aware datetime data.

**This is not an actual numpy dtype**, but a duck type.

**Parameters:**

**unit** : str, default “ns”

The precision of the datetime data. Currently limited to `"ns"`.

**tz** : str, int, or datetime.tzinfo

The timezone.

**Attributes**

| [`unit`](pandas.DatetimeTZDtype.unit.md#pandas.DatetimeTZDtype.unit) | The precision of the datetime data. |
| --- | --- |
| [`tz`](pandas.DatetimeTZDtype.tz.md#pandas.DatetimeTZDtype.tz) | The timezone. |

**Methods**

| **None** |  |
| --- | --- |

**Raises:**

**ZoneInfoNotFoundError**

When the requested timezone cannot be found.

**Examples**

```python
>>> from zoneinfo import ZoneInfo
>>> pd.DatetimeTZDtype(tz=ZoneInfo('UTC'))
datetime64[ns, UTC]
```

```python
>>> pd.DatetimeTZDtype(tz=ZoneInfo('Europe/Paris'))
datetime64[ns, Europe/Paris]
```
