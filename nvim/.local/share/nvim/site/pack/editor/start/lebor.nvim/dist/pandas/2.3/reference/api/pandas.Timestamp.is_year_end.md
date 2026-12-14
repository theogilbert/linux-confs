[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.is_year_end

# pandas.Timestamp.is_year_end

## `Timestamp.is_year_end`

Return True if date is last day of the year.

**Returns:**

**bool**

> **See also**
>
> **[`Timestamp.is_year_start`](pandas.Timestamp.is_year_start.md#pandas.Timestamp.is_year_start)**
>
> Similar property indicating the start of the year.

**Examples**

```python
>>> ts = pd.Timestamp(2020, 3, 14)
>>> ts.is_year_end
False
```

```python
>>> ts = pd.Timestamp(2020, 12, 31)
>>> ts.is_year_end
True
```
