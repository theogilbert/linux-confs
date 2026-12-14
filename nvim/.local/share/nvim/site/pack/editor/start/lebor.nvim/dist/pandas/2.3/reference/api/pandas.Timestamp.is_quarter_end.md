[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.is_quarter_end

# pandas.Timestamp.is_quarter_end

## `Timestamp.is_quarter_end`

Check if date is last day of the quarter.

**Returns:**

**bool**

True if date is last day of the quarter.

> **See also**
>
> **[`Timestamp.is_quarter_start`](pandas.Timestamp.is_quarter_start.md#pandas.Timestamp.is_quarter_start)**
>
> Similar property indicating the quarter start.
>
> **[`Timestamp.quarter`](pandas.Timestamp.quarter.md#pandas.Timestamp.quarter)**
>
> Return the quarter of the date.

**Examples**

```python
>>> ts = pd.Timestamp(2020, 3, 14)
>>> ts.is_quarter_end
False
```

```python
>>> ts = pd.Timestamp(2020, 3, 31)
>>> ts.is_quarter_end
True
```
