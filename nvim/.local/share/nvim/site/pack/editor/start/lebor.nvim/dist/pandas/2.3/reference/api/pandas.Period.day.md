[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period.day

# pandas.Period.day

## `Period.day`

Get day of the month that a Period falls on.

**Returns:**

**int**

> **See also**
>
> **[`Period.dayofweek`](pandas.Period.dayofweek.md#pandas.Period.dayofweek)**
>
> Get the day of the week.
>
> **[`Period.dayofyear`](pandas.Period.dayofyear.md#pandas.Period.dayofyear)**
>
> Get the day of the year.

**Examples**

```python
>>> p = pd.Period("2018-03-11", freq='h')
>>> p.day
11
```
