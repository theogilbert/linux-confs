[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period.daysinmonth

# pandas.Period.daysinmonth

## `Period.daysinmonth`

Get the total number of days of the month that this period falls on.

**Returns:**

**int**

> **See also**
>
> **[`Period.days_in_month`](pandas.Period.days_in_month.md#pandas.Period.days_in_month)**
>
> Return the days of the month.
>
> **[`Period.dayofyear`](pandas.Period.dayofyear.md#pandas.Period.dayofyear)**
>
> Return the day of the year.

**Examples**

```python
>>> p = pd.Period("2018-03-11", freq='h')
>>> p.daysinmonth
31
```
