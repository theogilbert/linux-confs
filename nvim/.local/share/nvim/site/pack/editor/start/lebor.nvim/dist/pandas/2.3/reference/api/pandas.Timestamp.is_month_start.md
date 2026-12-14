[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.is_month_start

# pandas.Timestamp.is_month_start

## `Timestamp.is_month_start`

Check if the date is the first day of the month.

**Returns:**

**bool**

True if the date is the first day of the month.

> **See also**
>
> **[`Timestamp.is_month_end`](pandas.Timestamp.is_month_end.md#pandas.Timestamp.is_month_end)**
>
> Similar property indicating the last day of the month.

**Examples**

```python
>>> ts = pd.Timestamp(2020, 3, 14)
>>> ts.is_month_start
False
```

```python
>>> ts = pd.Timestamp(2020, 1, 1)
>>> ts.is_month_start
True
```
