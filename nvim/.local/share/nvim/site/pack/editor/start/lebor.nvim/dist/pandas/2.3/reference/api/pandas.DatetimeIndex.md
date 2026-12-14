[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.DatetimeIndex

# pandas.DatetimeIndex

## `class pandas.DatetimeIndex(data=None, freq=<no_default>, tz=<no_default>, normalize=<no_default>, closed=<no_default>, ambiguous='raise', dayfirst=False, yearfirst=False, dtype=None, copy=False, name=None)`

Immutable ndarray-like of datetime64 data.

Represented internally as int64, and which can be boxed to Timestamp objects that are subclasses of datetime and carry metadata.

*Changed in version 2.0.0:* The various numeric date/time attributes ([`day`](pandas.DatetimeIndex.day.md#pandas.DatetimeIndex.day), [`month`](pandas.DatetimeIndex.month.md#pandas.DatetimeIndex.month), [`year`](pandas.DatetimeIndex.year.md#pandas.DatetimeIndex.year) etc.) now have dtype `int32`. Previously they had dtype `int64`.

**Parameters:**

**data** : array-like (1-dimensional)

Datetime-like data to construct index with.

**freq** : str or pandas offset object, optional

One of pandas date offset strings or corresponding objects. The string ‘infer’ can be passed in order to set the frequency of the index as the inferred frequency upon creation.

**tz** : pytz.timezone or dateutil.tz.tzfile or datetime.tzinfo or str

Set the Timezone of the data.

**normalize** : bool, default False

Normalize start/end dates to midnight before generating date range.

*Deprecated since version 2.1.0.*

**closed** : {‘left’, ‘right’}, optional

Set whether to include *start* and *end* that are on the boundary. The default includes boundary points on either end.

*Deprecated since version 2.1.0.*

**ambiguous** : ‘infer’, bool-ndarray, ‘NaT’, default ‘raise’

When clocks moved backward due to DST, ambiguous times may arise. For example in Central European Time (UTC+01), when going from 03:00 DST to 02:00 non-DST, 02:30:00 local time occurs both at 00:30:00 UTC and at 01:30:00 UTC. In such a situation, the *ambiguous* parameter dictates how ambiguous times should be handled.

- ‘infer’ will attempt to infer fall dst-transition hours based on order
- bool-ndarray where True signifies a DST time, False signifies a non-DST time (note that this flag is only applicable for ambiguous times)
- ‘NaT’ will return NaT where there are ambiguous times
- ‘raise’ will raise an AmbiguousTimeError if there are ambiguous times.

**dayfirst** : bool, default False

If True, parse dates in *data* with the day first order.

**yearfirst** : bool, default False

If True parse dates in *data* with the year first order.

**dtype** : numpy.dtype or DatetimeTZDtype or str, default None

Note that the only NumPy dtype allowed is *datetime64\[ns\]*.

**copy** : bool, default False

Make a copy of input ndarray.

**name** : label, default None

Name to be stored in the index.

**Attributes**

| [`year`](pandas.DatetimeIndex.year.md#pandas.DatetimeIndex.year) | The year of the datetime. |
| --- | --- |
| [`month`](pandas.DatetimeIndex.month.md#pandas.DatetimeIndex.month) | The month as January=1, December=12. |
| [`day`](pandas.DatetimeIndex.day.md#pandas.DatetimeIndex.day) | The day of the datetime. |
| [`hour`](pandas.DatetimeIndex.hour.md#pandas.DatetimeIndex.hour) | The hours of the datetime. |
| [`minute`](pandas.DatetimeIndex.minute.md#pandas.DatetimeIndex.minute) | The minutes of the datetime. |
| [`second`](pandas.DatetimeIndex.second.md#pandas.DatetimeIndex.second) | The seconds of the datetime. |
| [`microsecond`](pandas.DatetimeIndex.microsecond.md#pandas.DatetimeIndex.microsecond) | The microseconds of the datetime. |
| [`nanosecond`](pandas.DatetimeIndex.nanosecond.md#pandas.DatetimeIndex.nanosecond) | The nanoseconds of the datetime. |
| [`date`](pandas.DatetimeIndex.date.md#pandas.DatetimeIndex.date) | Returns numpy array of python [`datetime.date`](https://docs.python.org/3/library/datetime.html#datetime.date) objects. |
| [`time`](pandas.DatetimeIndex.time.md#pandas.DatetimeIndex.time) | Returns numpy array of [`datetime.time`](https://docs.python.org/3/library/datetime.html#datetime.time) objects. |
| [`timetz`](pandas.DatetimeIndex.timetz.md#pandas.DatetimeIndex.timetz) | Returns numpy array of [`datetime.time`](https://docs.python.org/3/library/datetime.html#datetime.time) objects with timezones. |
| [`dayofyear`](pandas.DatetimeIndex.dayofyear.md#pandas.DatetimeIndex.dayofyear) | The ordinal day of the year. |
| [`day_of_year`](pandas.DatetimeIndex.day_of_year.md#pandas.DatetimeIndex.day_of_year) | The ordinal day of the year. |
| [`dayofweek`](pandas.DatetimeIndex.dayofweek.md#pandas.DatetimeIndex.dayofweek) | The day of the week with Monday=0, Sunday=6. |
| [`day_of_week`](pandas.DatetimeIndex.day_of_week.md#pandas.DatetimeIndex.day_of_week) | The day of the week with Monday=0, Sunday=6. |
| [`weekday`](pandas.DatetimeIndex.weekday.md#pandas.DatetimeIndex.weekday) | The day of the week with Monday=0, Sunday=6. |
| [`quarter`](pandas.DatetimeIndex.quarter.md#pandas.DatetimeIndex.quarter) | The quarter of the date. |
| [`tz`](pandas.DatetimeIndex.tz.md#pandas.DatetimeIndex.tz) | Return the timezone. |
| [`freqstr`](pandas.DatetimeIndex.freqstr.md#pandas.DatetimeIndex.freqstr) | Return the frequency object as a string if it's set, otherwise None. |
| [`is_month_start`](pandas.DatetimeIndex.is_month_start.md#pandas.DatetimeIndex.is_month_start) | Indicates whether the date is the first day of the month. |
| [`is_month_end`](pandas.DatetimeIndex.is_month_end.md#pandas.DatetimeIndex.is_month_end) | Indicates whether the date is the last day of the month. |
| [`is_quarter_start`](pandas.DatetimeIndex.is_quarter_start.md#pandas.DatetimeIndex.is_quarter_start) | Indicator for whether the date is the first day of a quarter. |
| [`is_quarter_end`](pandas.DatetimeIndex.is_quarter_end.md#pandas.DatetimeIndex.is_quarter_end) | Indicator for whether the date is the last day of a quarter. |
| [`is_year_start`](pandas.DatetimeIndex.is_year_start.md#pandas.DatetimeIndex.is_year_start) | Indicate whether the date is the first day of a year. |
| [`is_year_end`](pandas.DatetimeIndex.is_year_end.md#pandas.DatetimeIndex.is_year_end) | Indicate whether the date is the last day of the year. |
| [`is_leap_year`](pandas.DatetimeIndex.is_leap_year.md#pandas.DatetimeIndex.is_leap_year) | Boolean indicator if the date belongs to a leap year. |
| [`inferred_freq`](pandas.DatetimeIndex.inferred_freq.md#pandas.DatetimeIndex.inferred_freq) | Tries to return a string representing a frequency generated by infer_freq. |

| **freq** |  |
| --- | --- |

**Methods**

| [`normalize`](pandas.DatetimeIndex.normalize.md#pandas.DatetimeIndex.normalize)(\*args, \*\*kwargs) | Convert times to midnight. |
| --- | --- |
| [`strftime`](pandas.DatetimeIndex.strftime.md#pandas.DatetimeIndex.strftime)(date_format) | Convert to Index using specified date_format. |
| [`snap`](pandas.DatetimeIndex.snap.md#pandas.DatetimeIndex.snap)(\[freq\]) | Snap time stamps to nearest occurring frequency. |
| [`tz_convert`](pandas.DatetimeIndex.tz_convert.md#pandas.DatetimeIndex.tz_convert)(tz) | Convert tz-aware Datetime Array/Index from one time zone to another. |
| [`tz_localize`](pandas.DatetimeIndex.tz_localize.md#pandas.DatetimeIndex.tz_localize)(tz\[, ambiguous, nonexistent\]) | Localize tz-naive Datetime Array/Index to tz-aware Datetime Array/Index. |
| [`round`](pandas.DatetimeIndex.round.md#pandas.DatetimeIndex.round)(\*args, \*\*kwargs) | Perform round operation on the data to the specified *freq*. |
| [`floor`](pandas.DatetimeIndex.floor.md#pandas.DatetimeIndex.floor)(\*args, \*\*kwargs) | Perform floor operation on the data to the specified *freq*. |
| [`ceil`](pandas.DatetimeIndex.ceil.md#pandas.DatetimeIndex.ceil)(\*args, \*\*kwargs) | Perform ceil operation on the data to the specified *freq*. |
| [`to_period`](pandas.DatetimeIndex.to_period.md#pandas.DatetimeIndex.to_period)(\*args, \*\*kwargs) | Cast to PeriodArray/PeriodIndex at a particular frequency. |
| [`to_pydatetime`](pandas.DatetimeIndex.to_pydatetime.md#pandas.DatetimeIndex.to_pydatetime)(\*args, \*\*kwargs) | Return an ndarray of `datetime.datetime` objects. |
| [`to_series`](pandas.DatetimeIndex.to_series.md#pandas.DatetimeIndex.to_series)(\[index, name\]) | Create a Series with both index and values equal to the index keys. |
| [`to_frame`](pandas.DatetimeIndex.to_frame.md#pandas.DatetimeIndex.to_frame)(\[index, name\]) | Create a DataFrame with a column containing the Index. |
| [`month_name`](pandas.DatetimeIndex.month_name.md#pandas.DatetimeIndex.month_name)(\*args, \*\*kwargs) | Return the month names with specified locale. |
| [`day_name`](pandas.DatetimeIndex.day_name.md#pandas.DatetimeIndex.day_name)(\*args, \*\*kwargs) | Return the day names with specified locale. |
| [`mean`](pandas.DatetimeIndex.mean.md#pandas.DatetimeIndex.mean)(\*\[, skipna, axis\]) | Return the mean value of the Array. |
| [`std`](pandas.DatetimeIndex.std.md#pandas.DatetimeIndex.std)(\*args, \*\*kwargs) | Return sample standard deviation over requested axis. |

> **See also**
>
> **[`Index`](pandas.Index.md#pandas.Index)**
>
> The base pandas Index type.
>
> **[`TimedeltaIndex`](pandas.TimedeltaIndex.md#pandas.TimedeltaIndex)**
>
> Index of timedelta64 data.
>
> **[`PeriodIndex`](pandas.PeriodIndex.md#pandas.PeriodIndex)**
>
> Index of Period data.
>
> **[`to_datetime`](pandas.to_datetime.md#pandas.to_datetime)**
>
> Convert argument to datetime.
>
> **[`date_range`](pandas.date_range.md#pandas.date_range)**
>
> Create a fixed-frequency DatetimeIndex.

**Notes**

To learn more about the frequency strings, please see [this link](https://pandas.pydata.org/pandas-docs/stable/user_guide/timeseries.html#offset-aliases).

**Examples**

```python
>>> idx = pd.DatetimeIndex(["1/1/2020 10:00:00+00:00", "2/1/2020 11:00:00+00:00"])
>>> idx
DatetimeIndex(['2020-01-01 10:00:00+00:00', '2020-02-01 11:00:00+00:00'],
dtype='datetime64[ns, UTC]', freq=None)
```
