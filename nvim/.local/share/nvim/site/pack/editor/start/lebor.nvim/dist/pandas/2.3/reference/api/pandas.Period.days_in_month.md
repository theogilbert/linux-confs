[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period.days_in_month

# pandas.Period.days_in_month

## `Period.days_in_month`

Get the total number of days in the month that this period falls on.

**Returns:**

**int**

> **See also**
>
> **[`Period.daysinmonth`](pandas.Period.daysinmonth.md#pandas.Period.daysinmonth)**
>
> Gets the number of days in the month.
>
> **`DatetimeIndex.daysinmonth`**
>
> Gets the number of days in the month.
>
> **[`calendar.monthrange`](https://docs.python.org/3/library/calendar.html#calendar.monthrange)**
>
> Returns a tuple containing weekday (0-6 ~ Mon-Sun) and number of days (28-31).

**Examples**

```python
>>> p = pd.Period('2018-2-17')
>>> p.days_in_month
28
```

```python
>>> pd.Period('2018-03-01').days_in_month
31
```

Handles the leap year case as well:

```python
>>> p = pd.Period('2016-2-17')
>>> p.days_in_month
29
```
