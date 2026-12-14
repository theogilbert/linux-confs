[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.to_numpy

# pandas.Timestamp.to_numpy

## `Timestamp.to_numpy(dtype=None, copy=False)`

Convert the Timestamp to a NumPy datetime64.

This is an alias method for *Timestamp.to_datetime64()*. The dtype and copy parameters are available here only for compatibility. Their values will not affect the return value.

**Returns:**

**numpy.datetime64**

> **See also**
>
> **`DatetimeIndex.to_numpy`**
>
> Similar method for DatetimeIndex.

**Examples**

```python
>>> ts = pd.Timestamp('2020-03-14T15:32:52.192548651')
>>> ts.to_numpy()
numpy.datetime64('2020-03-14T15:32:52.192548651')
```

Analogous for `pd.NaT`:

```python
>>> pd.NaT.to_numpy()
numpy.datetime64('NaT')
```
