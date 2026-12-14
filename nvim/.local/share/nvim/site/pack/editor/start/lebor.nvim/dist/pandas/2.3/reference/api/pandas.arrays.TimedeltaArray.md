[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.arrays.TimedeltaArray

# pandas.arrays.TimedeltaArray

## `class pandas.arrays.TimedeltaArray(values, dtype=None, freq=<no_default>, copy=False)`

Pandas ExtensionArray for timedelta data.

> **Warning**
>
> TimedeltaArray is currently experimental, and its API may change without warning. In particular, `TimedeltaArray.dtype` is expected to change to be an instance of an `ExtensionDtype` subclass.

**Parameters:**

**values** : array-like

The timedelta data.

**dtype** : numpy.dtype

Currently, only `numpy.dtype("timedelta64[ns]")` is accepted.

**freq** : Offset, optional

**copy** : bool, default False

Whether to copy the underlying array of data.

**Attributes**

| **None** |  |
| --- | --- |

**Methods**

| **None** |  |
| --- | --- |

**Examples**

```python
>>> pd.arrays.TimedeltaArray._from_sequence(pd.TimedeltaIndex(['1h', '2h']))
<TimedeltaArray>
['0 days 01:00:00', '0 days 02:00:00']
Length: 2, dtype: timedelta64[ns]
```
