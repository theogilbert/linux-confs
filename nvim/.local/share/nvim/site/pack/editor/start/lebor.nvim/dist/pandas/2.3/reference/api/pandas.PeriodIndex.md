[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.PeriodIndex

# pandas.PeriodIndex

## `class pandas.PeriodIndex(data=None, ordinal=None, freq=None, dtype=None, copy=False, name=None, **fields)`

Immutable ndarray holding ordinal values indicating regular periods in time.

Index keys are boxed to Period objects which carries the metadata (eg, frequency information).

**Parameters:**

**data** : array-like (1d int np.ndarray or PeriodArray), optional

Optional period-like data to construct index with.

**copy** : bool

Make a copy of input ndarray.

**freq** : str or period object, optional

One of pandas period strings or corresponding objects.

**year** : int, array, or Series, default None

*Deprecated since version 2.2.0:* Use PeriodIndex.from_fields instead.

**month** : int, array, or Series, default None

*Deprecated since version 2.2.0:* Use PeriodIndex.from_fields instead.

**quarter** : int, array, or Series, default None

*Deprecated since version 2.2.0:* Use PeriodIndex.from_fields instead.

**day** : int, array, or Series, default None

*Deprecated since version 2.2.0:* Use PeriodIndex.from_fields instead.

**hour** : int, array, or Series, default None

*Deprecated since version 2.2.0:* Use PeriodIndex.from_fields instead.

**minute** : int, array, or Series, default None

*Deprecated since version 2.2.0:* Use PeriodIndex.from_fields instead.

**second** : int, array, or Series, default None

*Deprecated since version 2.2.0:* Use PeriodIndex.from_fields instead.

**dtype** : str or PeriodDtype, default None

**Attributes**

| [`day`](pandas.PeriodIndex.day.md#pandas.PeriodIndex.day) | The days of the period. |
| --- | --- |
| [`dayofweek`](pandas.PeriodIndex.dayofweek.md#pandas.PeriodIndex.dayofweek) | The day of the week with Monday=0, Sunday=6. |
| [`day_of_week`](pandas.PeriodIndex.day_of_week.md#pandas.PeriodIndex.day_of_week) | The day of the week with Monday=0, Sunday=6. |
| [`dayofyear`](pandas.PeriodIndex.dayofyear.md#pandas.PeriodIndex.dayofyear) | The ordinal day of the year. |
| [`day_of_year`](pandas.PeriodIndex.day_of_year.md#pandas.PeriodIndex.day_of_year) | The ordinal day of the year. |
| [`days_in_month`](pandas.PeriodIndex.days_in_month.md#pandas.PeriodIndex.days_in_month) | The number of days in the month. |
| [`daysinmonth`](pandas.PeriodIndex.daysinmonth.md#pandas.PeriodIndex.daysinmonth) | The number of days in the month. |
| [`end_time`](pandas.PeriodIndex.end_time.md#pandas.PeriodIndex.end_time) | Get the Timestamp for the end of the period. |
| [`freqstr`](pandas.PeriodIndex.freqstr.md#pandas.PeriodIndex.freqstr) | Return the frequency object as a string if it's set, otherwise None. |
| [`hour`](pandas.PeriodIndex.hour.md#pandas.PeriodIndex.hour) | The hour of the period. |
| [`is_leap_year`](pandas.PeriodIndex.is_leap_year.md#pandas.PeriodIndex.is_leap_year) | Logical indicating if the date belongs to a leap year. |
| [`minute`](pandas.PeriodIndex.minute.md#pandas.PeriodIndex.minute) | The minute of the period. |
| [`month`](pandas.PeriodIndex.month.md#pandas.PeriodIndex.month) | The month as January=1, December=12. |
| [`quarter`](pandas.PeriodIndex.quarter.md#pandas.PeriodIndex.quarter) | The quarter of the date. |
| [`second`](pandas.PeriodIndex.second.md#pandas.PeriodIndex.second) | The second of the period. |
| [`start_time`](pandas.PeriodIndex.start_time.md#pandas.PeriodIndex.start_time) | Get the Timestamp for the start of the period. |
| [`week`](pandas.PeriodIndex.week.md#pandas.PeriodIndex.week) | The week ordinal of the year. |
| [`weekday`](pandas.PeriodIndex.weekday.md#pandas.PeriodIndex.weekday) | The day of the week with Monday=0, Sunday=6. |
| [`weekofyear`](pandas.PeriodIndex.weekofyear.md#pandas.PeriodIndex.weekofyear) | The week ordinal of the year. |
| [`year`](pandas.PeriodIndex.year.md#pandas.PeriodIndex.year) | The year of the period. |

| **freq** |  |
| --- | --- |
| **qyear** |  |

**Methods**

| [`asfreq`](pandas.PeriodIndex.asfreq.md#pandas.PeriodIndex.asfreq)(\[freq, how\]) | Convert the PeriodArray to the specified frequency *freq*. |
| --- | --- |
| [`strftime`](pandas.PeriodIndex.strftime.md#pandas.PeriodIndex.strftime)(\*args, \*\*kwargs) | Convert to Index using specified date_format. |
| [`to_timestamp`](pandas.PeriodIndex.to_timestamp.md#pandas.PeriodIndex.to_timestamp)(\[freq, how\]) | Cast to DatetimeArray/Index. |

| **from_fields** |  |
| --- | --- |
| **from_ordinals** |  |

> **See also**
>
> **[`Index`](pandas.Index.md#pandas.Index)**
>
> The base pandas Index type.
>
> **[`Period`](pandas.Period.md#pandas.Period)**
>
> Represents a period of time.
>
> **[`DatetimeIndex`](pandas.DatetimeIndex.md#pandas.DatetimeIndex)**
>
> Index with datetime64 data.
>
> **[`TimedeltaIndex`](pandas.TimedeltaIndex.md#pandas.TimedeltaIndex)**
>
> Index of timedelta64 data.
>
> **[`period_range`](pandas.period_range.md#pandas.period_range)**
>
> Create a fixed-frequency PeriodIndex.

**Examples**

```python
>>> idx = pd.PeriodIndex.from_fields(year=[2000, 2002], quarter=[1, 3])
>>> idx
PeriodIndex(['2000Q1', '2002Q3'], dtype='period[Q-DEC]')
```
