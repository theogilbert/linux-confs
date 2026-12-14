[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.is_quarter_start

# pandas.Timestamp.is_quarter_start

## `Timestamp.is_quarter_start`

Check if the date is the first day of the quarter.

**Returns:**

**bool**

True if date is first day of the quarter.

> **See also**
>
> **[`Timestamp.is_quarter_end`](pandas.Timestamp.is_quarter_end.md#pandas.Timestamp.is_quarter_end)**
>
> Similar property indicating the quarter end.
>
> **[`Timestamp.quarter`](pandas.Timestamp.quarter.md#pandas.Timestamp.quarter)**
>
> Return the quarter of the date.

**Examples**

```python
>>> ts = pd.Timestamp(2020, 3, 14)
>>> ts.is_quarter_start
False
```

```python
>>> ts = pd.Timestamp(2020, 4, 1)
>>> ts.is_quarter_start
True
```
