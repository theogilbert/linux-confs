[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.PeriodIndex](pandas.PeriodIndex.md) » pandas.PeriodIndex.end_time

# pandas.PeriodIndex.end_time

## `property PeriodIndex.end_time`

Get the Timestamp for the end of the period.

**Returns:**

**Timestamp**

> **See also**
>
> **[`Period.start_time`](pandas.Period.start_time.md#pandas.Period.start_time)**
>
> Return the start Timestamp.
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

For Period:

```python
>>> pd.Period('2020-01', 'D').end_time
Timestamp('2020-01-01 23:59:59.999999999')
```

For Series:

```python
>>> period_index = pd.period_range('2020-1-1 00:00', '2020-3-1 00:00', freq='M')
>>> s = pd.Series(period_index)
>>> s
0   2020-01
1   2020-02
2   2020-03
dtype: period[M]
>>> s.dt.end_time
0   2020-01-31 23:59:59.999999999
1   2020-02-29 23:59:59.999999999
2   2020-03-31 23:59:59.999999999
dtype: datetime64[ns]
```

For PeriodIndex:

```python
>>> idx = pd.PeriodIndex(["2023-01", "2023-02", "2023-03"], freq="M")
>>> idx.end_time
DatetimeIndex(['2023-01-31 23:59:59.999999999',
               '2023-02-28 23:59:59.999999999',
               '2023-03-31 23:59:59.999999999'],
               dtype='datetime64[ns]', freq=None)
```
