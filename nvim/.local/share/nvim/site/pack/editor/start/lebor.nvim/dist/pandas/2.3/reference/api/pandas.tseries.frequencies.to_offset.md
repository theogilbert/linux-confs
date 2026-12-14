[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.frequencies.to_offset

# pandas.tseries.frequencies.to_offset

## `pandas.tseries.frequencies.to_offset(freq, is_period=False)`

Return DateOffset object from string or datetime.timedelta object.

**Parameters:**

**freq** : str, datetime.timedelta, BaseOffset or None

**Returns:**

**BaseOffset subclass or None**

**Raises:**

**ValueError**

If freq is an invalid frequency

> **See also**
>
> **`BaseOffset`**
>
> Standard kind of date increment used for a date range.

**Examples**

```python
>>> from pandas.tseries.frequencies import to_offset
>>> to_offset("5min")
<5 * Minutes>
```

```python
>>> to_offset("1D1h")
<25 * Hours>
```

```python
>>> to_offset("2W")
<2 * Weeks: weekday=6>
```

```python
>>> to_offset("2B")
<2 * BusinessDays>
```

```python
>>> to_offset(pd.Timedelta(days=1))
<Day>
```

```python
>>> to_offset(pd.offsets.Hour())
<Hour>
```
