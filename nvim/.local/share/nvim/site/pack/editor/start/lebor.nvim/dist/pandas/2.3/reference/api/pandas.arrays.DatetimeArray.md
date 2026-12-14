[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.arrays.DatetimeArray

# pandas.arrays.DatetimeArray

## `class pandas.arrays.DatetimeArray(values, dtype=None, freq=<no_default>, copy=False)`

Pandas ExtensionArray for tz-naive or tz-aware datetime data.

> **Warning**
>
> DatetimeArray is currently experimental, and its API may change without warning. In particular, `DatetimeArray.dtype` is expected to change to always be an instance of an `ExtensionDtype` subclass.

**Parameters:**

**values** : Series, Index, DatetimeArray, ndarray

The datetime data.

For DatetimeArray *values* (or a Series or Index boxing one), *dtype* and *freq* will be extracted from *values*.

**dtype** : numpy.dtype or DatetimeTZDtype

Note that the only NumPy dtype allowed is ‘datetime64\[ns\]’.

**freq** : str or Offset, optional

The frequency.

**copy** : bool, default False

Whether to copy the underlying array of values.

**Attributes**

| **None** |  |
| --- | --- |

**Methods**

| **None** |  |
| --- | --- |

**Examples**

```python
>>> pd.arrays.DatetimeArray._from_sequence(
...    pd.DatetimeIndex(['2023-01-01', '2023-01-02'], freq='D'))
<DatetimeArray>
['2023-01-01 00:00:00', '2023-01-02 00:00:00']
Length: 2, dtype: datetime64[ns]
```
