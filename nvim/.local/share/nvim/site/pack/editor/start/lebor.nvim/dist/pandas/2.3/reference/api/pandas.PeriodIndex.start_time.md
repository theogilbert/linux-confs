[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.PeriodIndex](pandas.PeriodIndex.md) » pandas.PeriodIndex.start_time

# pandas.PeriodIndex.start_time

## `property PeriodIndex.start_time`

Get the Timestamp for the start of the period.

**Returns:**

**Timestamp**

> **See also**
>
> **[`Period.end_time`](pandas.Period.end_time.md#pandas.Period.end_time)**
>
> Return the end Timestamp.
>
> **[`Period.dayofyear`](pandas.Period.dayofyear.md#pandas.Period.dayofyear)**
>
> Return the day of year.
>
> **[`Period.daysinmonth`](pandas.Period.daysinmonth.md#pandas.Period.daysinmonth)**
>
> Return the days in that month.
>
> **[`Period.dayofweek`](pandas.Period.dayofweek.md#pandas.Period.dayofweek)**
>
> Return the day of the week.

**Examples**

```python
>>> period = pd.Period('2012-1-1', freq='D')
>>> period
Period('2012-01-01', 'D')
```

```python
>>> period.start_time
Timestamp('2012-01-01 00:00:00')
```

```python
>>> period.end_time
Timestamp('2012-01-01 23:59:59.999999999')
```
