[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period

# pandas.Period

## `class pandas.Period(value=None, freq=None, ordinal=None, year=None, month=None, quarter=None, day=None, hour=None, minute=None, second=None)`

Represents a period of time.

**Parameters:**

**value** : Period, str, datetime, date or pandas.Timestamp, default None

The time period represented (e.g., ‘4Q2005’). This represents neither the start or the end of the period, but rather the entire period itself.

**freq** : str, default None

One of pandas period strings or corresponding objects. Accepted strings are listed in the [period alias section](../../user_guide/timeseries.md#timeseries-period-aliases) in the user docs. If value is datetime, freq is required.

**ordinal** : int, default None

The period offset from the proleptic Gregorian epoch.

**year** : int, default None

Year value of the period.

**month** : int, default 1

Month value of the period.

**quarter** : int, default None

Quarter value of the period.

**day** : int, default 1

Day value of the period.

**hour** : int, default 0

Hour value of the period.

**minute** : int, default 0

Minute value of the period.

**second** : int, default 0

Second value of the period.

**Examples**

```python
>>> period = pd.Period('2012-1-1', freq='D')
>>> period
Period('2012-01-01', 'D')
```

**Attributes**

| [`day`](pandas.Period.day.md#pandas.Period.day) | Get day of the month that a Period falls on. |
| --- | --- |
| [`day_of_week`](pandas.Period.day_of_week.md#pandas.Period.day_of_week) | Day of the week the period lies in, with Monday=0 and Sunday=6. |
| [`day_of_year`](pandas.Period.day_of_year.md#pandas.Period.day_of_year) | Return the day of the year. |
| [`dayofweek`](pandas.Period.dayofweek.md#pandas.Period.dayofweek) | Day of the week the period lies in, with Monday=0 and Sunday=6. |
| [`dayofyear`](pandas.Period.dayofyear.md#pandas.Period.dayofyear) | Return the day of the year. |
| [`days_in_month`](pandas.Period.days_in_month.md#pandas.Period.days_in_month) | Get the total number of days in the month that this period falls on. |
| [`daysinmonth`](pandas.Period.daysinmonth.md#pandas.Period.daysinmonth) | Get the total number of days of the month that this period falls on. |
| [`end_time`](pandas.Period.end_time.md#pandas.Period.end_time) | Get the Timestamp for the end of the period. |
| [`freq`](pandas.Period.freq.md#pandas.Period.freq) |  |
| [`freqstr`](pandas.Period.freqstr.md#pandas.Period.freqstr) | Return a string representation of the frequency. |
| [`hour`](pandas.Period.hour.md#pandas.Period.hour) | Get the hour of the day component of the Period. |
| [`is_leap_year`](pandas.Period.is_leap_year.md#pandas.Period.is_leap_year) | Return True if the period's year is in a leap year. |
| [`minute`](pandas.Period.minute.md#pandas.Period.minute) | Get minute of the hour component of the Period. |
| [`month`](pandas.Period.month.md#pandas.Period.month) | Return the month this Period falls on. |
| [`ordinal`](pandas.Period.ordinal.md#pandas.Period.ordinal) |  |
| [`quarter`](pandas.Period.quarter.md#pandas.Period.quarter) | Return the quarter this Period falls on. |
| [`qyear`](pandas.Period.qyear.md#pandas.Period.qyear) | Fiscal year the Period lies in according to its starting-quarter. |
| [`second`](pandas.Period.second.md#pandas.Period.second) | Get the second component of the Period. |
| [`start_time`](pandas.Period.start_time.md#pandas.Period.start_time) | Get the Timestamp for the start of the period. |
| [`week`](pandas.Period.week.md#pandas.Period.week) | Get the week of the year on the given Period. |
| [`weekday`](pandas.Period.weekday.md#pandas.Period.weekday) | Day of the week the period lies in, with Monday=0 and Sunday=6. |
| [`weekofyear`](pandas.Period.weekofyear.md#pandas.Period.weekofyear) | Get the week of the year on the given Period. |
| [`year`](pandas.Period.year.md#pandas.Period.year) | Return the year this Period falls on. |

**Methods**

| [`asfreq`](pandas.Period.asfreq.md#pandas.Period.asfreq)(freq\[, how\]) | Convert Period to desired frequency, at the start or end of the interval. |
| --- | --- |
| [`now`](pandas.Period.now.md#pandas.Period.now)(freq) | Return the period of now's date. |
| [`strftime`](pandas.Period.strftime.md#pandas.Period.strftime)(fmt) | Returns a formatted string representation of the [`Period`](#pandas.Period). |
| [`to_timestamp`](pandas.Period.to_timestamp.md#pandas.Period.to_timestamp)(\[freq, how\]) | Return the Timestamp representation of the Period. |
