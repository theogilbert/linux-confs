[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp

# pandas.Timestamp

## `class pandas.Timestamp(ts_input=<object object>, year=None, month=None, day=None, hour=None, minute=None, second=None, microsecond=None, tzinfo=None, *, nanosecond=None, tz=None, unit=None, fold=None)`

Pandas replacement for python datetime.datetime object.

Timestamp is the pandas equivalent of python’s Datetime and is interchangeable with it in most cases. It’s the type used for the entries that make up a DatetimeIndex, and other timeseries oriented data structures in pandas.

**Parameters:**

**ts_input** : datetime-like, str, int, float

Value to be converted to Timestamp.

**year, month, day** : int

**hour, minute, second, microsecond** : int, optional, default 0

**tzinfo** : datetime.tzinfo, optional, default None

**nanosecond** : int, optional, default 0

**tz** : str, pytz.timezone, dateutil.tz.tzfile or None

Time zone for time which Timestamp will have.

**unit** : str

Unit used for conversion if ts_input is of type int or float. The valid values are ‘D’, ‘h’, ‘m’, ‘s’, ‘ms’, ‘us’, and ‘ns’. For example, ‘s’ means seconds and ‘ms’ means milliseconds.

For float inputs, the result will be stored in nanoseconds, and the unit attribute will be set as `'ns'`.

**fold** : {0, 1}, default None, keyword-only

Due to daylight saving time, one wall clock time can occur twice when shifting from summer to winter time; fold describes whether the datetime-like corresponds to the first (0) or the second time (1) the wall clock hits the ambiguous time.

**Notes**

There are essentially three calling conventions for the constructor. The primary form accepts four parameters. They can be passed by position or keyword.

The other two forms mimic the parameters from `datetime.datetime`. They can be passed by either position or keyword, but not both mixed together.

**Examples**

Using the primary calling convention:

This converts a datetime-like string

```python
>>> pd.Timestamp('2017-01-01T12')
Timestamp('2017-01-01 12:00:00')
```

This converts a float representing a Unix epoch in units of seconds

```python
>>> pd.Timestamp(1513393355.5, unit='s')
Timestamp('2017-12-16 03:02:35.500000')
```

This converts an int representing a Unix-epoch in units of seconds and for a particular timezone

```python
>>> pd.Timestamp(1513393355, unit='s', tz='US/Pacific')
Timestamp('2017-12-15 19:02:35-0800', tz='US/Pacific')
```

Using the other two forms that mimic the API for `datetime.datetime`:

```python
>>> pd.Timestamp(2017, 1, 1, 12)
Timestamp('2017-01-01 12:00:00')
```

```python
>>> pd.Timestamp(year=2017, month=1, day=1, hour=12)
Timestamp('2017-01-01 12:00:00')
```

**Attributes**

| [`asm8`](pandas.Timestamp.asm8.md#pandas.Timestamp.asm8) | Return numpy datetime64 format in nanoseconds. |
| --- | --- |
| [`day`](pandas.Timestamp.day.md#pandas.Timestamp.day) |  |
| [`day_of_week`](pandas.Timestamp.day_of_week.md#pandas.Timestamp.day_of_week) | Return day of the week. |
| [`day_of_year`](pandas.Timestamp.day_of_year.md#pandas.Timestamp.day_of_year) | Return the day of the year. |
| [`dayofweek`](pandas.Timestamp.dayofweek.md#pandas.Timestamp.dayofweek) | Return day of the week. |
| [`dayofyear`](pandas.Timestamp.dayofyear.md#pandas.Timestamp.dayofyear) | Return the day of the year. |
| [`days_in_month`](pandas.Timestamp.days_in_month.md#pandas.Timestamp.days_in_month) | Return the number of days in the month. |
| [`daysinmonth`](pandas.Timestamp.daysinmonth.md#pandas.Timestamp.daysinmonth) | Return the number of days in the month. |
| [`fold`](pandas.Timestamp.fold.md#pandas.Timestamp.fold) |  |
| [`hour`](pandas.Timestamp.hour.md#pandas.Timestamp.hour) |  |
| [`is_leap_year`](pandas.Timestamp.is_leap_year.md#pandas.Timestamp.is_leap_year) | Return True if year is a leap year. |
| [`is_month_end`](pandas.Timestamp.is_month_end.md#pandas.Timestamp.is_month_end) | Check if the date is the last day of the month. |
| [`is_month_start`](pandas.Timestamp.is_month_start.md#pandas.Timestamp.is_month_start) | Check if the date is the first day of the month. |
| [`is_quarter_end`](pandas.Timestamp.is_quarter_end.md#pandas.Timestamp.is_quarter_end) | Check if date is last day of the quarter. |
| [`is_quarter_start`](pandas.Timestamp.is_quarter_start.md#pandas.Timestamp.is_quarter_start) | Check if the date is the first day of the quarter. |
| [`is_year_end`](pandas.Timestamp.is_year_end.md#pandas.Timestamp.is_year_end) | Return True if date is last day of the year. |
| [`is_year_start`](pandas.Timestamp.is_year_start.md#pandas.Timestamp.is_year_start) | Return True if date is first day of the year. |
| [`max`](pandas.Timestamp.max.md#pandas.Timestamp.max) |  |
| [`microsecond`](pandas.Timestamp.microsecond.md#pandas.Timestamp.microsecond) |  |
| [`min`](pandas.Timestamp.min.md#pandas.Timestamp.min) |  |
| [`minute`](pandas.Timestamp.minute.md#pandas.Timestamp.minute) |  |
| [`month`](pandas.Timestamp.month.md#pandas.Timestamp.month) |  |
| [`nanosecond`](pandas.Timestamp.nanosecond.md#pandas.Timestamp.nanosecond) |  |
| [`quarter`](pandas.Timestamp.quarter.md#pandas.Timestamp.quarter) | Return the quarter of the year. |
| [`resolution`](pandas.Timestamp.resolution.md#pandas.Timestamp.resolution) |  |
| [`second`](pandas.Timestamp.second.md#pandas.Timestamp.second) |  |
| [`tz`](pandas.Timestamp.tz.md#pandas.Timestamp.tz) | Alias for tzinfo. |
| [`tzinfo`](pandas.Timestamp.tzinfo.md#pandas.Timestamp.tzinfo) |  |
| [`unit`](pandas.Timestamp.unit.md#pandas.Timestamp.unit) | The abbreviation associated with self.\_creso. |
| [`value`](pandas.Timestamp.value.md#pandas.Timestamp.value) |  |
| [`week`](pandas.Timestamp.week.md#pandas.Timestamp.week) | Return the week number of the year. |
| [`weekofyear`](pandas.Timestamp.weekofyear.md#pandas.Timestamp.weekofyear) | Return the week number of the year. |
| [`year`](pandas.Timestamp.year.md#pandas.Timestamp.year) |  |

**Methods**

| [`as_unit`](pandas.Timestamp.as_unit.md#pandas.Timestamp.as_unit)(unit\[, round_ok\]) | Convert the underlying int64 representaton to the given unit. |
| --- | --- |
| [`astimezone`](pandas.Timestamp.astimezone.md#pandas.Timestamp.astimezone)(tz) | Convert timezone-aware Timestamp to another time zone. |
| [`ceil`](pandas.Timestamp.ceil.md#pandas.Timestamp.ceil)(freq\[, ambiguous, nonexistent\]) | Return a new Timestamp ceiled to this resolution. |
| [`combine`](pandas.Timestamp.combine.md#pandas.Timestamp.combine)(date, time) | Combine date, time into datetime with same date and time fields. |
| [`ctime`](pandas.Timestamp.ctime.md#pandas.Timestamp.ctime)() | Return ctime() style string. |
| [`date`](pandas.Timestamp.date.md#pandas.Timestamp.date)() | Return date object with same year, month and day. |
| [`day_name`](pandas.Timestamp.day_name.md#pandas.Timestamp.day_name)(\[locale\]) | Return the day name of the Timestamp with specified locale. |
| [`dst`](pandas.Timestamp.dst.md#pandas.Timestamp.dst)() | Return the daylight saving time (DST) adjustment. |
| [`floor`](pandas.Timestamp.floor.md#pandas.Timestamp.floor)(freq\[, ambiguous, nonexistent\]) | Return a new Timestamp floored to this resolution. |
| `fromisocalendar` | int, int, int -> Construct a date from the ISO year, week number and weekday. |
| `fromisoformat` | string -> datetime from datetime.isoformat() output |
| [`fromordinal`](pandas.Timestamp.fromordinal.md#pandas.Timestamp.fromordinal)(ordinal\[, tz\]) | Construct a timestamp from a a proleptic Gregorian ordinal. |
| [`fromtimestamp`](pandas.Timestamp.fromtimestamp.md#pandas.Timestamp.fromtimestamp)(ts) | Transform timestamp\[, tz\] to tz's local time from POSIX timestamp. |
| [`isocalendar`](pandas.Timestamp.isocalendar.md#pandas.Timestamp.isocalendar)() | Return a named tuple containing ISO year, week number, and weekday. |
| [`isoformat`](pandas.Timestamp.isoformat.md#pandas.Timestamp.isoformat)(\[sep, timespec\]) | Return the time formatted according to ISO 8601. |
| [`isoweekday`](pandas.Timestamp.isoweekday.md#pandas.Timestamp.isoweekday)() | Return the day of the week represented by the date. |
| [`month_name`](pandas.Timestamp.month_name.md#pandas.Timestamp.month_name)(\[locale\]) | Return the month name of the Timestamp with specified locale. |
| [`normalize`](pandas.Timestamp.normalize.md#pandas.Timestamp.normalize)() | Normalize Timestamp to midnight, preserving tz information. |
| [`now`](pandas.Timestamp.now.md#pandas.Timestamp.now)(\[tz\]) | Return new Timestamp object representing current time local to tz. |
| [`replace`](pandas.Timestamp.replace.md#pandas.Timestamp.replace)(\[year, month, day, hour, minute, ...\]) | Implements datetime.replace, handles nanoseconds. |
| [`round`](pandas.Timestamp.round.md#pandas.Timestamp.round)(freq\[, ambiguous, nonexistent\]) | Round the Timestamp to the specified resolution. |
| [`strftime`](pandas.Timestamp.strftime.md#pandas.Timestamp.strftime)(format) | Return a formatted string of the Timestamp. |
| [`strptime`](pandas.Timestamp.strptime.md#pandas.Timestamp.strptime)(string, format) | Function is not implemented. |
| [`time`](pandas.Timestamp.time.md#pandas.Timestamp.time)() | Return time object with same time but with tzinfo=None. |
| [`timestamp`](pandas.Timestamp.timestamp.md#pandas.Timestamp.timestamp)() | Return POSIX timestamp as float. |
| [`timetuple`](pandas.Timestamp.timetuple.md#pandas.Timestamp.timetuple)() | Return time tuple, compatible with time.localtime(). |
| [`timetz`](pandas.Timestamp.timetz.md#pandas.Timestamp.timetz)() | Return time object with same time and tzinfo. |
| [`to_datetime64`](pandas.Timestamp.to_datetime64.md#pandas.Timestamp.to_datetime64)() | Return a numpy.datetime64 object with same precision. |
| [`to_julian_date`](pandas.Timestamp.to_julian_date.md#pandas.Timestamp.to_julian_date)() | Convert TimeStamp to a Julian Date. |
| [`to_numpy`](pandas.Timestamp.to_numpy.md#pandas.Timestamp.to_numpy)(\[dtype, copy\]) | Convert the Timestamp to a NumPy datetime64. |
| [`to_period`](pandas.Timestamp.to_period.md#pandas.Timestamp.to_period)(\[freq\]) | Return an period of which this timestamp is an observation. |
| [`to_pydatetime`](pandas.Timestamp.to_pydatetime.md#pandas.Timestamp.to_pydatetime)(\[warn\]) | Convert a Timestamp object to a native Python datetime object. |
| [`today`](pandas.Timestamp.today.md#pandas.Timestamp.today)(\[tz\]) | Return the current time in the local timezone. |
| [`toordinal`](pandas.Timestamp.toordinal.md#pandas.Timestamp.toordinal)() | Return proleptic Gregorian ordinal. |
| [`tz_convert`](pandas.Timestamp.tz_convert.md#pandas.Timestamp.tz_convert)(tz) | Convert timezone-aware Timestamp to another time zone. |
| [`tz_localize`](pandas.Timestamp.tz_localize.md#pandas.Timestamp.tz_localize)(tz\[, ambiguous, nonexistent\]) | Localize the Timestamp to a timezone. |
| [`tzname`](pandas.Timestamp.tzname.md#pandas.Timestamp.tzname)() | Return time zone name. |
| [`utcfromtimestamp`](pandas.Timestamp.utcfromtimestamp.md#pandas.Timestamp.utcfromtimestamp)(ts) | Construct a timezone-aware UTC datetime from a POSIX timestamp. |
| [`utcnow`](pandas.Timestamp.utcnow.md#pandas.Timestamp.utcnow)() | Return a new Timestamp representing UTC day and time. |
| [`utcoffset`](pandas.Timestamp.utcoffset.md#pandas.Timestamp.utcoffset)() | Return utc offset. |
| [`utctimetuple`](pandas.Timestamp.utctimetuple.md#pandas.Timestamp.utctimetuple)() | Return UTC time tuple, compatible with time.localtime(). |
| [`weekday`](pandas.Timestamp.weekday.md#pandas.Timestamp.weekday)() | Return the day of the week represented by the date. |
