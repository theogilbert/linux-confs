[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.is_year_start

# pandas.Timestamp.is_year_start

## `Timestamp.is_year_start`

Return True if date is first day of the year.

**Returns:**

**bool**

> **See also**
>
> **[`Timestamp.is_year_end`](pandas.Timestamp.is_year_end.md#pandas.Timestamp.is_year_end)**
>
> Similar property indicating the end of the year.

**Examples**

```python
>>> ts = pd.Timestamp(2020, 3, 14)
>>> ts.is_year_start
False
```

```python
>>> ts = pd.Timestamp(2020, 1, 1)
>>> ts.is_year_start
True
```
