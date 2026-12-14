[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » pandas arrays, scalars, and data types

# pandas arrays, scalars, and data types

## Objects

For most data types, pandas uses NumPy arrays as the concrete objects contained with a [`Index`](api/pandas.Index.md#pandas.Index), [`Series`](api/pandas.Series.md#pandas.Series), or [`DataFrame`](api/pandas.DataFrame.md#pandas.DataFrame).

For some data types, pandas extends NumPy’s type system. String aliases for these types can be found at [dtypes](../user_guide/basics.md#basics-dtypes).

| Kind of Data | pandas Data Type | Scalar | Array |
| --- | --- | --- | --- |
| TZ-aware datetime | [`DatetimeTZDtype`](api/pandas.DatetimeTZDtype.md#pandas.DatetimeTZDtype) | [`Timestamp`](api/pandas.Timestamp.md#pandas.Timestamp) | [Datetimes](#api-arrays-datetime) |
| Timedeltas | (none) | [`Timedelta`](api/pandas.Timedelta.md#pandas.Timedelta) | [Timedeltas](#api-arrays-timedelta) |
| Period (time spans) | [`PeriodDtype`](api/pandas.PeriodDtype.md#pandas.PeriodDtype) | [`Period`](api/pandas.Period.md#pandas.Period) | [Periods](#api-arrays-period) |
| Intervals | [`IntervalDtype`](api/pandas.IntervalDtype.md#pandas.IntervalDtype) | [`Interval`](api/pandas.Interval.md#pandas.Interval) | [Intervals](#api-arrays-interval) |
| Nullable Integer | [`Int64Dtype`](api/pandas.Int64Dtype.md#pandas.Int64Dtype), … | (none) | [Nullable integer](#api-arrays-integer-na) |
| Nullable Float | [`Float64Dtype`](api/pandas.Float64Dtype.md#pandas.Float64Dtype), … | (none) | [Nullable float](#api-arrays-float-na) |
| Categorical | [`CategoricalDtype`](api/pandas.CategoricalDtype.md#pandas.CategoricalDtype) | (none) | [Categoricals](#api-arrays-categorical) |
| Sparse | [`SparseDtype`](api/pandas.SparseDtype.md#pandas.SparseDtype) | (none) | [Sparse](#api-arrays-sparse) |
| Strings | [`StringDtype`](api/pandas.StringDtype.md#pandas.StringDtype) | [`str`](https://docs.python.org/3/library/stdtypes.html#str) | [Strings](#api-arrays-string) |
| Nullable Boolean | [`BooleanDtype`](api/pandas.BooleanDtype.md#pandas.BooleanDtype) | [`bool`](https://docs.python.org/3/library/functions.html#bool) | [Nullable Boolean](#api-arrays-bool) |
| PyArrow | [`ArrowDtype`](api/pandas.ArrowDtype.md#pandas.ArrowDtype) | Python Scalars or [`NA`](api/pandas.NA.md#pandas.NA) | [PyArrow](#api-arrays-arrow) |

pandas and third-party libraries can extend NumPy’s type system (see [Extension types](https://pandas.pydata.org/pandas-docs/version/2.3/development/extending.html#extending-extension-types)). The top-level [`array()`](api/pandas.array.md#pandas.array) method can be used to create a new array, which may be stored in a [`Series`](api/pandas.Series.md#pandas.Series), [`Index`](api/pandas.Index.md#pandas.Index), or as a column in a [`DataFrame`](api/pandas.DataFrame.md#pandas.DataFrame).

| [`array`](api/pandas.array.md#pandas.array)(data\[, dtype, copy\]) | Create an array. |
| --- | --- |

### PyArrow

> **Warning**
>
> This feature is experimental, and the API can change in a future release without warning.

The [`arrays.ArrowExtensionArray`](api/pandas.arrays.ArrowExtensionArray.md#pandas.arrays.ArrowExtensionArray) is backed by a [`pyarrow.ChunkedArray`](https://arrow.apache.org/docs/python/generated/pyarrow.ChunkedArray.html#pyarrow.ChunkedArray) with a [`pyarrow.DataType`](https://arrow.apache.org/docs/python/generated/pyarrow.DataType.html#pyarrow.DataType) instead of a NumPy array and data type. The `.dtype` of a [`arrays.ArrowExtensionArray`](api/pandas.arrays.ArrowExtensionArray.md#pandas.arrays.ArrowExtensionArray) is an [`ArrowDtype`](api/pandas.ArrowDtype.md#pandas.ArrowDtype).

[Pyarrow](https://arrow.apache.org/docs/python/index.html) provides similar array and [data type](https://arrow.apache.org/docs/python/api/datatypes.html) support as NumPy including first-class nullability support for all data types, immutability and more.

The table below shows the equivalent pyarrow-backed (`pa`), pandas extension, and numpy (`np`) types that are recognized by pandas. Pyarrow-backed types below need to be passed into [`ArrowDtype`](api/pandas.ArrowDtype.md#pandas.ArrowDtype) to be recognized by pandas e.g. `pd.ArrowDtype(pa.bool_())`

| PyArrow type | pandas extension type | NumPy type |
| --- | --- | --- |
| [`pyarrow.bool_()`](https://arrow.apache.org/docs/python/generated/pyarrow.bool_.html#pyarrow.bool_) | [`BooleanDtype`](api/pandas.BooleanDtype.md#pandas.BooleanDtype) | `np.bool_` |
| [`pyarrow.int8()`](https://arrow.apache.org/docs/python/generated/pyarrow.int8.html#pyarrow.int8) | [`Int8Dtype`](api/pandas.Int8Dtype.md#pandas.Int8Dtype) | `np.int8` |
| [`pyarrow.int16()`](https://arrow.apache.org/docs/python/generated/pyarrow.int16.html#pyarrow.int16) | [`Int16Dtype`](api/pandas.Int16Dtype.md#pandas.Int16Dtype) | `np.int16` |
| [`pyarrow.int32()`](https://arrow.apache.org/docs/python/generated/pyarrow.int32.html#pyarrow.int32) | [`Int32Dtype`](api/pandas.Int32Dtype.md#pandas.Int32Dtype) | `np.int32` |
| [`pyarrow.int64()`](https://arrow.apache.org/docs/python/generated/pyarrow.int64.html#pyarrow.int64) | [`Int64Dtype`](api/pandas.Int64Dtype.md#pandas.Int64Dtype) | `np.int64` |
| [`pyarrow.uint8()`](https://arrow.apache.org/docs/python/generated/pyarrow.uint8.html#pyarrow.uint8) | [`UInt8Dtype`](api/pandas.UInt8Dtype.md#pandas.UInt8Dtype) | `np.uint8` |
| [`pyarrow.uint16()`](https://arrow.apache.org/docs/python/generated/pyarrow.uint16.html#pyarrow.uint16) | [`UInt16Dtype`](api/pandas.UInt16Dtype.md#pandas.UInt16Dtype) | `np.uint16` |
| [`pyarrow.uint32()`](https://arrow.apache.org/docs/python/generated/pyarrow.uint32.html#pyarrow.uint32) | [`UInt32Dtype`](api/pandas.UInt32Dtype.md#pandas.UInt32Dtype) | `np.uint32` |
| [`pyarrow.uint64()`](https://arrow.apache.org/docs/python/generated/pyarrow.uint64.html#pyarrow.uint64) | [`UInt64Dtype`](api/pandas.UInt64Dtype.md#pandas.UInt64Dtype) | `np.uint64` |
| [`pyarrow.float32()`](https://arrow.apache.org/docs/python/generated/pyarrow.float32.html#pyarrow.float32) | [`Float32Dtype`](api/pandas.Float32Dtype.md#pandas.Float32Dtype) | `np.float32` |
| [`pyarrow.float64()`](https://arrow.apache.org/docs/python/generated/pyarrow.float64.html#pyarrow.float64) | [`Float64Dtype`](api/pandas.Float64Dtype.md#pandas.Float64Dtype) | `np.float64` |
| [`pyarrow.time32()`](https://arrow.apache.org/docs/python/generated/pyarrow.time32.html#pyarrow.time32) | (none) | (none) |
| [`pyarrow.time64()`](https://arrow.apache.org/docs/python/generated/pyarrow.time64.html#pyarrow.time64) | (none) | (none) |
| [`pyarrow.timestamp()`](https://arrow.apache.org/docs/python/generated/pyarrow.timestamp.html#pyarrow.timestamp) | [`DatetimeTZDtype`](api/pandas.DatetimeTZDtype.md#pandas.DatetimeTZDtype) | `np.datetime64` |
| [`pyarrow.date32()`](https://arrow.apache.org/docs/python/generated/pyarrow.date32.html#pyarrow.date32) | (none) | (none) |
| [`pyarrow.date64()`](https://arrow.apache.org/docs/python/generated/pyarrow.date64.html#pyarrow.date64) | (none) | (none) |
| [`pyarrow.duration()`](https://arrow.apache.org/docs/python/generated/pyarrow.duration.html#pyarrow.duration) | (none) | `np.timedelta64` |
| [`pyarrow.binary()`](https://arrow.apache.org/docs/python/generated/pyarrow.binary.html#pyarrow.binary) | (none) | (none) |
| [`pyarrow.string()`](https://arrow.apache.org/docs/python/generated/pyarrow.string.html#pyarrow.string) | [`StringDtype`](api/pandas.StringDtype.md#pandas.StringDtype) | `np.str_` |
| [`pyarrow.decimal128()`](https://arrow.apache.org/docs/python/generated/pyarrow.decimal128.html#pyarrow.decimal128) | (none) | (none) |
| [`pyarrow.list_()`](https://arrow.apache.org/docs/python/generated/pyarrow.list_.html#pyarrow.list_) | (none) | (none) |
| [`pyarrow.map_()`](https://arrow.apache.org/docs/python/generated/pyarrow.map_.html#pyarrow.map_) | (none) | (none) |
| [`pyarrow.dictionary()`](https://arrow.apache.org/docs/python/generated/pyarrow.dictionary.html#pyarrow.dictionary) | [`CategoricalDtype`](api/pandas.CategoricalDtype.md#pandas.CategoricalDtype) | (none) |

> **Note**
>
> Pyarrow-backed string support is provided by both `pd.StringDtype("pyarrow")` and `pd.ArrowDtype(pa.string())`. `pd.StringDtype("pyarrow")` is described below in the [string section](#api-arrays-string) and will be returned if the string alias `"string[pyarrow]"` is specified. `pd.ArrowDtype(pa.string())` generally has better interoperability with [`ArrowDtype`](api/pandas.ArrowDtype.md#pandas.ArrowDtype) of different types.

While individual values in an [`arrays.ArrowExtensionArray`](api/pandas.arrays.ArrowExtensionArray.md#pandas.arrays.ArrowExtensionArray) are stored as a PyArrow objects, scalars are **returned** as Python scalars corresponding to the data type, e.g. a PyArrow int64 will be returned as Python int, or [`NA`](api/pandas.NA.md#pandas.NA) for missing values.

| [`arrays.ArrowExtensionArray`](api/pandas.arrays.ArrowExtensionArray.md#pandas.arrays.ArrowExtensionArray)(values) | Pandas ExtensionArray backed by a PyArrow ChunkedArray. |
| --- | --- |

| [`ArrowDtype`](api/pandas.ArrowDtype.md#pandas.ArrowDtype)(pyarrow_dtype) | An ExtensionDtype for PyArrow data types. |
| --- | --- |

For more information, please see the [PyArrow user guide](../user_guide/pyarrow.md#pyarrow)

### Datetimes

NumPy cannot natively represent timezone-aware datetimes. pandas supports this with the [`arrays.DatetimeArray`](api/pandas.arrays.DatetimeArray.md#pandas.arrays.DatetimeArray) extension array, which can hold timezone-naive or timezone-aware values.

[`Timestamp`](api/pandas.Timestamp.md#pandas.Timestamp), a subclass of [`datetime.datetime`](https://docs.python.org/3/library/datetime.html#datetime.datetime), is pandas’ scalar type for timezone-naive or timezone-aware datetime data. [`NaT`](api/pandas.NaT.md#pandas.NaT) is the missing value for datetime data.

| [`Timestamp`](api/pandas.Timestamp.md#pandas.Timestamp)(\[ts_input, year, month, day, ...\]) | Pandas replacement for python datetime.datetime object. |
| --- | --- |

#### Properties

| [`Timestamp.asm8`](api/pandas.Timestamp.asm8.md#pandas.Timestamp.asm8) | Return numpy datetime64 format in nanoseconds. |
| --- | --- |
| [`Timestamp.day`](api/pandas.Timestamp.day.md#pandas.Timestamp.day) |  |
| [`Timestamp.dayofweek`](api/pandas.Timestamp.dayofweek.md#pandas.Timestamp.dayofweek) | Return day of the week. |
| [`Timestamp.day_of_week`](api/pandas.Timestamp.day_of_week.md#pandas.Timestamp.day_of_week) | Return day of the week. |
| [`Timestamp.dayofyear`](api/pandas.Timestamp.dayofyear.md#pandas.Timestamp.dayofyear) | Return the day of the year. |
| [`Timestamp.day_of_year`](api/pandas.Timestamp.day_of_year.md#pandas.Timestamp.day_of_year) | Return the day of the year. |
| [`Timestamp.days_in_month`](api/pandas.Timestamp.days_in_month.md#pandas.Timestamp.days_in_month) | Return the number of days in the month. |
| [`Timestamp.daysinmonth`](api/pandas.Timestamp.daysinmonth.md#pandas.Timestamp.daysinmonth) | Return the number of days in the month. |
| [`Timestamp.fold`](api/pandas.Timestamp.fold.md#pandas.Timestamp.fold) |  |
| [`Timestamp.hour`](api/pandas.Timestamp.hour.md#pandas.Timestamp.hour) |  |
| [`Timestamp.is_leap_year`](api/pandas.Timestamp.is_leap_year.md#pandas.Timestamp.is_leap_year) | Return True if year is a leap year. |
| [`Timestamp.is_month_end`](api/pandas.Timestamp.is_month_end.md#pandas.Timestamp.is_month_end) | Check if the date is the last day of the month. |
| [`Timestamp.is_month_start`](api/pandas.Timestamp.is_month_start.md#pandas.Timestamp.is_month_start) | Check if the date is the first day of the month. |
| [`Timestamp.is_quarter_end`](api/pandas.Timestamp.is_quarter_end.md#pandas.Timestamp.is_quarter_end) | Check if date is last day of the quarter. |
| [`Timestamp.is_quarter_start`](api/pandas.Timestamp.is_quarter_start.md#pandas.Timestamp.is_quarter_start) | Check if the date is the first day of the quarter. |
| [`Timestamp.is_year_end`](api/pandas.Timestamp.is_year_end.md#pandas.Timestamp.is_year_end) | Return True if date is last day of the year. |
| [`Timestamp.is_year_start`](api/pandas.Timestamp.is_year_start.md#pandas.Timestamp.is_year_start) | Return True if date is first day of the year. |
| [`Timestamp.max`](api/pandas.Timestamp.max.md#pandas.Timestamp.max) |  |
| [`Timestamp.microsecond`](api/pandas.Timestamp.microsecond.md#pandas.Timestamp.microsecond) |  |
| [`Timestamp.min`](api/pandas.Timestamp.min.md#pandas.Timestamp.min) |  |
| [`Timestamp.minute`](api/pandas.Timestamp.minute.md#pandas.Timestamp.minute) |  |
| [`Timestamp.month`](api/pandas.Timestamp.month.md#pandas.Timestamp.month) |  |
| [`Timestamp.nanosecond`](api/pandas.Timestamp.nanosecond.md#pandas.Timestamp.nanosecond) |  |
| [`Timestamp.quarter`](api/pandas.Timestamp.quarter.md#pandas.Timestamp.quarter) | Return the quarter of the year. |
| [`Timestamp.resolution`](api/pandas.Timestamp.resolution.md#pandas.Timestamp.resolution) |  |
| [`Timestamp.second`](api/pandas.Timestamp.second.md#pandas.Timestamp.second) |  |
| [`Timestamp.tz`](api/pandas.Timestamp.tz.md#pandas.Timestamp.tz) | Alias for tzinfo. |
| [`Timestamp.tzinfo`](api/pandas.Timestamp.tzinfo.md#pandas.Timestamp.tzinfo) |  |
| [`Timestamp.unit`](api/pandas.Timestamp.unit.md#pandas.Timestamp.unit) | The abbreviation associated with self.\_creso. |
| [`Timestamp.value`](api/pandas.Timestamp.value.md#pandas.Timestamp.value) |  |
| [`Timestamp.week`](api/pandas.Timestamp.week.md#pandas.Timestamp.week) | Return the week number of the year. |
| [`Timestamp.weekofyear`](api/pandas.Timestamp.weekofyear.md#pandas.Timestamp.weekofyear) | Return the week number of the year. |
| [`Timestamp.year`](api/pandas.Timestamp.year.md#pandas.Timestamp.year) |  |

#### Methods

| [`Timestamp.as_unit`](api/pandas.Timestamp.as_unit.md#pandas.Timestamp.as_unit)(unit\[, round_ok\]) | Convert the underlying int64 representaton to the given unit. |
| --- | --- |
| [`Timestamp.astimezone`](api/pandas.Timestamp.astimezone.md#pandas.Timestamp.astimezone)(tz) | Convert timezone-aware Timestamp to another time zone. |
| [`Timestamp.ceil`](api/pandas.Timestamp.ceil.md#pandas.Timestamp.ceil)(freq\[, ambiguous, nonexistent\]) | Return a new Timestamp ceiled to this resolution. |
| [`Timestamp.combine`](api/pandas.Timestamp.combine.md#pandas.Timestamp.combine)(date, time) | Combine date, time into datetime with same date and time fields. |
| [`Timestamp.ctime`](api/pandas.Timestamp.ctime.md#pandas.Timestamp.ctime)() | Return ctime() style string. |
| [`Timestamp.date`](api/pandas.Timestamp.date.md#pandas.Timestamp.date)() | Return date object with same year, month and day. |
| [`Timestamp.day_name`](api/pandas.Timestamp.day_name.md#pandas.Timestamp.day_name)(\[locale\]) | Return the day name of the Timestamp with specified locale. |
| [`Timestamp.dst`](api/pandas.Timestamp.dst.md#pandas.Timestamp.dst)() | Return the daylight saving time (DST) adjustment. |
| [`Timestamp.floor`](api/pandas.Timestamp.floor.md#pandas.Timestamp.floor)(freq\[, ambiguous, nonexistent\]) | Return a new Timestamp floored to this resolution. |
| [`Timestamp.fromordinal`](api/pandas.Timestamp.fromordinal.md#pandas.Timestamp.fromordinal)(ordinal\[, tz\]) | Construct a timestamp from a a proleptic Gregorian ordinal. |
| [`Timestamp.fromtimestamp`](api/pandas.Timestamp.fromtimestamp.md#pandas.Timestamp.fromtimestamp)(ts) | Transform timestamp\[, tz\] to tz's local time from POSIX timestamp. |
| [`Timestamp.isocalendar`](api/pandas.Timestamp.isocalendar.md#pandas.Timestamp.isocalendar)() | Return a named tuple containing ISO year, week number, and weekday. |
| [`Timestamp.isoformat`](api/pandas.Timestamp.isoformat.md#pandas.Timestamp.isoformat)(\[sep, timespec\]) | Return the time formatted according to ISO 8601. |
| [`Timestamp.isoweekday`](api/pandas.Timestamp.isoweekday.md#pandas.Timestamp.isoweekday)() | Return the day of the week represented by the date. |
| [`Timestamp.month_name`](api/pandas.Timestamp.month_name.md#pandas.Timestamp.month_name)(\[locale\]) | Return the month name of the Timestamp with specified locale. |
| [`Timestamp.normalize`](api/pandas.Timestamp.normalize.md#pandas.Timestamp.normalize)() | Normalize Timestamp to midnight, preserving tz information. |
| [`Timestamp.now`](api/pandas.Timestamp.now.md#pandas.Timestamp.now)(\[tz\]) | Return new Timestamp object representing current time local to tz. |
| [`Timestamp.replace`](api/pandas.Timestamp.replace.md#pandas.Timestamp.replace)(\[year, month, day, hour, ...\]) | Implements datetime.replace, handles nanoseconds. |
| [`Timestamp.round`](api/pandas.Timestamp.round.md#pandas.Timestamp.round)(freq\[, ambiguous, nonexistent\]) | Round the Timestamp to the specified resolution. |
| [`Timestamp.strftime`](api/pandas.Timestamp.strftime.md#pandas.Timestamp.strftime)(format) | Return a formatted string of the Timestamp. |
| [`Timestamp.strptime`](api/pandas.Timestamp.strptime.md#pandas.Timestamp.strptime)(string, format) | Function is not implemented. |
| [`Timestamp.time`](api/pandas.Timestamp.time.md#pandas.Timestamp.time)() | Return time object with same time but with tzinfo=None. |
| [`Timestamp.timestamp`](api/pandas.Timestamp.timestamp.md#pandas.Timestamp.timestamp)() | Return POSIX timestamp as float. |
| [`Timestamp.timetuple`](api/pandas.Timestamp.timetuple.md#pandas.Timestamp.timetuple)() | Return time tuple, compatible with time.localtime(). |
| [`Timestamp.timetz`](api/pandas.Timestamp.timetz.md#pandas.Timestamp.timetz)() | Return time object with same time and tzinfo. |
| [`Timestamp.to_datetime64`](api/pandas.Timestamp.to_datetime64.md#pandas.Timestamp.to_datetime64)() | Return a numpy.datetime64 object with same precision. |
| [`Timestamp.to_numpy`](api/pandas.Timestamp.to_numpy.md#pandas.Timestamp.to_numpy)(\[dtype, copy\]) | Convert the Timestamp to a NumPy datetime64. |
| [`Timestamp.to_julian_date`](api/pandas.Timestamp.to_julian_date.md#pandas.Timestamp.to_julian_date)() | Convert TimeStamp to a Julian Date. |
| [`Timestamp.to_period`](api/pandas.Timestamp.to_period.md#pandas.Timestamp.to_period)(\[freq\]) | Return an period of which this timestamp is an observation. |
| [`Timestamp.to_pydatetime`](api/pandas.Timestamp.to_pydatetime.md#pandas.Timestamp.to_pydatetime)(\[warn\]) | Convert a Timestamp object to a native Python datetime object. |
| [`Timestamp.today`](api/pandas.Timestamp.today.md#pandas.Timestamp.today)(\[tz\]) | Return the current time in the local timezone. |
| [`Timestamp.toordinal`](api/pandas.Timestamp.toordinal.md#pandas.Timestamp.toordinal)() | Return proleptic Gregorian ordinal. |
| [`Timestamp.tz_convert`](api/pandas.Timestamp.tz_convert.md#pandas.Timestamp.tz_convert)(tz) | Convert timezone-aware Timestamp to another time zone. |
| [`Timestamp.tz_localize`](api/pandas.Timestamp.tz_localize.md#pandas.Timestamp.tz_localize)(tz\[, ambiguous, ...\]) | Localize the Timestamp to a timezone. |
| [`Timestamp.tzname`](api/pandas.Timestamp.tzname.md#pandas.Timestamp.tzname)() | Return time zone name. |
| [`Timestamp.utcfromtimestamp`](api/pandas.Timestamp.utcfromtimestamp.md#pandas.Timestamp.utcfromtimestamp)(ts) | Construct a timezone-aware UTC datetime from a POSIX timestamp. |
| [`Timestamp.utcnow`](api/pandas.Timestamp.utcnow.md#pandas.Timestamp.utcnow)() | Return a new Timestamp representing UTC day and time. |
| [`Timestamp.utcoffset`](api/pandas.Timestamp.utcoffset.md#pandas.Timestamp.utcoffset)() | Return utc offset. |
| [`Timestamp.utctimetuple`](api/pandas.Timestamp.utctimetuple.md#pandas.Timestamp.utctimetuple)() | Return UTC time tuple, compatible with time.localtime(). |
| [`Timestamp.weekday`](api/pandas.Timestamp.weekday.md#pandas.Timestamp.weekday)() | Return the day of the week represented by the date. |

A collection of timestamps may be stored in a [`arrays.DatetimeArray`](api/pandas.arrays.DatetimeArray.md#pandas.arrays.DatetimeArray). For timezone-aware data, the `.dtype` of a [`arrays.DatetimeArray`](api/pandas.arrays.DatetimeArray.md#pandas.arrays.DatetimeArray) is a [`DatetimeTZDtype`](api/pandas.DatetimeTZDtype.md#pandas.DatetimeTZDtype). For timezone-naive data, `np.dtype("datetime64[ns]")` is used.

If the data are timezone-aware, then every value in the array must have the same timezone.

| [`arrays.DatetimeArray`](api/pandas.arrays.DatetimeArray.md#pandas.arrays.DatetimeArray)(values\[, dtype, freq, copy\]) | Pandas ExtensionArray for tz-naive or tz-aware datetime data. |
| --- | --- |

| [`DatetimeTZDtype`](api/pandas.DatetimeTZDtype.md#pandas.DatetimeTZDtype)(\[unit, tz\]) | An ExtensionDtype for timezone-aware datetime data. |
| --- | --- |

### Timedeltas

NumPy can natively represent timedeltas. pandas provides [`Timedelta`](api/pandas.Timedelta.md#pandas.Timedelta) for symmetry with [`Timestamp`](api/pandas.Timestamp.md#pandas.Timestamp). [`NaT`](api/pandas.NaT.md#pandas.NaT) is the missing value for timedelta data.

| [`Timedelta`](api/pandas.Timedelta.md#pandas.Timedelta)(\[value, unit\]) | Represents a duration, the difference between two dates or times. |
| --- | --- |

#### Properties

| [`Timedelta.asm8`](api/pandas.Timedelta.asm8.md#pandas.Timedelta.asm8) | Return a numpy timedelta64 array scalar view. |
| --- | --- |
| [`Timedelta.components`](api/pandas.Timedelta.components.md#pandas.Timedelta.components) | Return a components namedtuple-like. |
| [`Timedelta.days`](api/pandas.Timedelta.days.md#pandas.Timedelta.days) | Returns the days of the timedelta. |
| [`Timedelta.max`](api/pandas.Timedelta.max.md#pandas.Timedelta.max) |  |
| [`Timedelta.microseconds`](api/pandas.Timedelta.microseconds.md#pandas.Timedelta.microseconds) |  |
| [`Timedelta.min`](api/pandas.Timedelta.min.md#pandas.Timedelta.min) |  |
| [`Timedelta.nanoseconds`](api/pandas.Timedelta.nanoseconds.md#pandas.Timedelta.nanoseconds) | Return the number of nanoseconds (n), where 0 <= n < 1 microsecond. |
| [`Timedelta.resolution`](api/pandas.Timedelta.resolution.md#pandas.Timedelta.resolution) |  |
| [`Timedelta.seconds`](api/pandas.Timedelta.seconds.md#pandas.Timedelta.seconds) | Return the total hours, minutes, and seconds of the timedelta as seconds. |
| [`Timedelta.unit`](api/pandas.Timedelta.unit.md#pandas.Timedelta.unit) |  |
| [`Timedelta.value`](api/pandas.Timedelta.value.md#pandas.Timedelta.value) |  |
| [`Timedelta.view`](api/pandas.Timedelta.view.md#pandas.Timedelta.view)(dtype) | Array view compatibility. |

#### Methods

| [`Timedelta.as_unit`](api/pandas.Timedelta.as_unit.md#pandas.Timedelta.as_unit)(unit\[, round_ok\]) | Convert the underlying int64 representation to the given unit. |
| --- | --- |
| [`Timedelta.ceil`](api/pandas.Timedelta.ceil.md#pandas.Timedelta.ceil)(freq) | Return a new Timedelta ceiled to this resolution. |
| [`Timedelta.floor`](api/pandas.Timedelta.floor.md#pandas.Timedelta.floor)(freq) | Return a new Timedelta floored to this resolution. |
| [`Timedelta.isoformat`](api/pandas.Timedelta.isoformat.md#pandas.Timedelta.isoformat)() | Format the Timedelta as ISO 8601 Duration. |
| [`Timedelta.round`](api/pandas.Timedelta.round.md#pandas.Timedelta.round)(freq) | Round the Timedelta to the specified resolution. |
| [`Timedelta.to_pytimedelta`](api/pandas.Timedelta.to_pytimedelta.md#pandas.Timedelta.to_pytimedelta)() | Convert a pandas Timedelta object into a python `datetime.timedelta` object. |
| [`Timedelta.to_timedelta64`](api/pandas.Timedelta.to_timedelta64.md#pandas.Timedelta.to_timedelta64)() | Return a numpy.timedelta64 object with 'ns' precision. |
| [`Timedelta.to_numpy`](api/pandas.Timedelta.to_numpy.md#pandas.Timedelta.to_numpy)(\[dtype, copy\]) | Convert the Timedelta to a NumPy timedelta64. |
| [`Timedelta.total_seconds`](api/pandas.Timedelta.total_seconds.md#pandas.Timedelta.total_seconds)() | Total seconds in the duration. |

A collection of [`Timedelta`](api/pandas.Timedelta.md#pandas.Timedelta) may be stored in a `TimedeltaArray`.

| [`arrays.TimedeltaArray`](api/pandas.arrays.TimedeltaArray.md#pandas.arrays.TimedeltaArray)(values\[, dtype, freq, ...\]) | Pandas ExtensionArray for timedelta data. |
| --- | --- |

### Periods

pandas represents spans of times as [`Period`](api/pandas.Period.md#pandas.Period) objects.

### Period

| [`Period`](api/pandas.Period.md#pandas.Period)(\[value, freq, ordinal, year, month, ...\]) | Represents a period of time. |
| --- | --- |

#### Properties

| [`Period.day`](api/pandas.Period.day.md#pandas.Period.day) | Get day of the month that a Period falls on. |
| --- | --- |
| [`Period.dayofweek`](api/pandas.Period.dayofweek.md#pandas.Period.dayofweek) | Day of the week the period lies in, with Monday=0 and Sunday=6. |
| [`Period.day_of_week`](api/pandas.Period.day_of_week.md#pandas.Period.day_of_week) | Day of the week the period lies in, with Monday=0 and Sunday=6. |
| [`Period.dayofyear`](api/pandas.Period.dayofyear.md#pandas.Period.dayofyear) | Return the day of the year. |
| [`Period.day_of_year`](api/pandas.Period.day_of_year.md#pandas.Period.day_of_year) | Return the day of the year. |
| [`Period.days_in_month`](api/pandas.Period.days_in_month.md#pandas.Period.days_in_month) | Get the total number of days in the month that this period falls on. |
| [`Period.daysinmonth`](api/pandas.Period.daysinmonth.md#pandas.Period.daysinmonth) | Get the total number of days of the month that this period falls on. |
| [`Period.end_time`](api/pandas.Period.end_time.md#pandas.Period.end_time) | Get the Timestamp for the end of the period. |
| [`Period.freq`](api/pandas.Period.freq.md#pandas.Period.freq) |  |
| [`Period.freqstr`](api/pandas.Period.freqstr.md#pandas.Period.freqstr) | Return a string representation of the frequency. |
| [`Period.hour`](api/pandas.Period.hour.md#pandas.Period.hour) | Get the hour of the day component of the Period. |
| [`Period.is_leap_year`](api/pandas.Period.is_leap_year.md#pandas.Period.is_leap_year) | Return True if the period's year is in a leap year. |
| [`Period.minute`](api/pandas.Period.minute.md#pandas.Period.minute) | Get minute of the hour component of the Period. |
| [`Period.month`](api/pandas.Period.month.md#pandas.Period.month) | Return the month this Period falls on. |
| [`Period.ordinal`](api/pandas.Period.ordinal.md#pandas.Period.ordinal) |  |
| [`Period.quarter`](api/pandas.Period.quarter.md#pandas.Period.quarter) | Return the quarter this Period falls on. |
| [`Period.qyear`](api/pandas.Period.qyear.md#pandas.Period.qyear) | Fiscal year the Period lies in according to its starting-quarter. |
| [`Period.second`](api/pandas.Period.second.md#pandas.Period.second) | Get the second component of the Period. |
| [`Period.start_time`](api/pandas.Period.start_time.md#pandas.Period.start_time) | Get the Timestamp for the start of the period. |
| [`Period.week`](api/pandas.Period.week.md#pandas.Period.week) | Get the week of the year on the given Period. |
| [`Period.weekday`](api/pandas.Period.weekday.md#pandas.Period.weekday) | Day of the week the period lies in, with Monday=0 and Sunday=6. |
| [`Period.weekofyear`](api/pandas.Period.weekofyear.md#pandas.Period.weekofyear) | Get the week of the year on the given Period. |
| [`Period.year`](api/pandas.Period.year.md#pandas.Period.year) | Return the year this Period falls on. |

#### Methods

| [`Period.asfreq`](api/pandas.Period.asfreq.md#pandas.Period.asfreq)(freq\[, how\]) | Convert Period to desired frequency, at the start or end of the interval. |
| --- | --- |
| [`Period.now`](api/pandas.Period.now.md#pandas.Period.now)(freq) | Return the period of now's date. |
| [`Period.strftime`](api/pandas.Period.strftime.md#pandas.Period.strftime)(fmt) | Returns a formatted string representation of the [`Period`](api/pandas.Period.md#pandas.Period). |
| [`Period.to_timestamp`](api/pandas.Period.to_timestamp.md#pandas.Period.to_timestamp)(\[freq, how\]) | Return the Timestamp representation of the Period. |

A collection of [`Period`](api/pandas.Period.md#pandas.Period) may be stored in a [`arrays.PeriodArray`](api/pandas.arrays.PeriodArray.md#pandas.arrays.PeriodArray). Every period in a [`arrays.PeriodArray`](api/pandas.arrays.PeriodArray.md#pandas.arrays.PeriodArray) must have the same `freq`.

| [`arrays.PeriodArray`](api/pandas.arrays.PeriodArray.md#pandas.arrays.PeriodArray)(values\[, dtype, freq, copy\]) | Pandas ExtensionArray for storing Period data. |
| --- | --- |

| [`PeriodDtype`](api/pandas.PeriodDtype.md#pandas.PeriodDtype)(freq) | An ExtensionDtype for Period data. |
| --- | --- |

### Intervals

Arbitrary intervals can be represented as [`Interval`](api/pandas.Interval.md#pandas.Interval) objects.

| [`Interval`](api/pandas.Interval.md#pandas.Interval) | Immutable object implementing an Interval, a bounded slice-like interval. |
| --- | --- |

#### Properties

| [`Interval.closed`](api/pandas.Interval.closed.md#pandas.Interval.closed) | String describing the inclusive side the intervals. |
| --- | --- |
| [`Interval.closed_left`](api/pandas.Interval.closed_left.md#pandas.Interval.closed_left) | Check if the interval is closed on the left side. |
| [`Interval.closed_right`](api/pandas.Interval.closed_right.md#pandas.Interval.closed_right) | Check if the interval is closed on the right side. |
| [`Interval.is_empty`](api/pandas.Interval.is_empty.md#pandas.Interval.is_empty) | Indicates if an interval is empty, meaning it contains no points. |
| [`Interval.left`](api/pandas.Interval.left.md#pandas.Interval.left) | Left bound for the interval. |
| [`Interval.length`](api/pandas.Interval.length.md#pandas.Interval.length) | Return the length of the Interval. |
| [`Interval.mid`](api/pandas.Interval.mid.md#pandas.Interval.mid) | Return the midpoint of the Interval. |
| [`Interval.open_left`](api/pandas.Interval.open_left.md#pandas.Interval.open_left) | Check if the interval is open on the left side. |
| [`Interval.open_right`](api/pandas.Interval.open_right.md#pandas.Interval.open_right) | Check if the interval is open on the right side. |
| [`Interval.overlaps`](api/pandas.Interval.overlaps.md#pandas.Interval.overlaps)(other) | Check whether two Interval objects overlap. |
| [`Interval.right`](api/pandas.Interval.right.md#pandas.Interval.right) | Right bound for the interval. |

A collection of intervals may be stored in an [`arrays.IntervalArray`](api/pandas.arrays.IntervalArray.md#pandas.arrays.IntervalArray).

| [`arrays.IntervalArray`](api/pandas.arrays.IntervalArray.md#pandas.arrays.IntervalArray)(data\[, closed, dtype, ...\]) | Pandas array for interval data that are closed on the same side. |
| --- | --- |

| [`IntervalDtype`](api/pandas.IntervalDtype.md#pandas.IntervalDtype)(\[subtype, closed\]) | An ExtensionDtype for Interval data. |
| --- | --- |

### Nullable integer

[`numpy.ndarray`](https://numpy.org/doc/stable/reference/generated/numpy.ndarray.html#numpy.ndarray) cannot natively represent integer-data with missing values. pandas provides this through [`arrays.IntegerArray`](api/pandas.arrays.IntegerArray.md#pandas.arrays.IntegerArray).

| [`arrays.IntegerArray`](api/pandas.arrays.IntegerArray.md#pandas.arrays.IntegerArray)(values, mask\[, copy\]) | Array of integer (optional missing) values. |
| --- | --- |

| [`Int8Dtype`](api/pandas.Int8Dtype.md#pandas.Int8Dtype)() | An ExtensionDtype for int8 integer data. |
| --- | --- |
| [`Int16Dtype`](api/pandas.Int16Dtype.md#pandas.Int16Dtype)() | An ExtensionDtype for int16 integer data. |
| [`Int32Dtype`](api/pandas.Int32Dtype.md#pandas.Int32Dtype)() | An ExtensionDtype for int32 integer data. |
| [`Int64Dtype`](api/pandas.Int64Dtype.md#pandas.Int64Dtype)() | An ExtensionDtype for int64 integer data. |
| [`UInt8Dtype`](api/pandas.UInt8Dtype.md#pandas.UInt8Dtype)() | An ExtensionDtype for uint8 integer data. |
| [`UInt16Dtype`](api/pandas.UInt16Dtype.md#pandas.UInt16Dtype)() | An ExtensionDtype for uint16 integer data. |
| [`UInt32Dtype`](api/pandas.UInt32Dtype.md#pandas.UInt32Dtype)() | An ExtensionDtype for uint32 integer data. |
| [`UInt64Dtype`](api/pandas.UInt64Dtype.md#pandas.UInt64Dtype)() | An ExtensionDtype for uint64 integer data. |

### Nullable float

| [`arrays.FloatingArray`](api/pandas.arrays.FloatingArray.md#pandas.arrays.FloatingArray)(values, mask\[, copy\]) | Array of floating (optional missing) values. |
| --- | --- |

| [`Float32Dtype`](api/pandas.Float32Dtype.md#pandas.Float32Dtype)() | An ExtensionDtype for float32 data. |
| --- | --- |
| [`Float64Dtype`](api/pandas.Float64Dtype.md#pandas.Float64Dtype)() | An ExtensionDtype for float64 data. |

### Categoricals

pandas defines a custom data type for representing data that can take only a limited, fixed set of values. The dtype of a [`Categorical`](api/pandas.Categorical.md#pandas.Categorical) can be described by a [`CategoricalDtype`](api/pandas.CategoricalDtype.md#pandas.CategoricalDtype).

| [`CategoricalDtype`](api/pandas.CategoricalDtype.md#pandas.CategoricalDtype)(\[categories, ordered\]) | Type for categorical data with the categories and orderedness. |
| --- | --- |

| [`CategoricalDtype.categories`](api/pandas.CategoricalDtype.categories.md#pandas.CategoricalDtype.categories) | An `Index` containing the unique categories allowed. |
| --- | --- |
| [`CategoricalDtype.ordered`](api/pandas.CategoricalDtype.ordered.md#pandas.CategoricalDtype.ordered) | Whether the categories have an ordered relationship. |

Categorical data can be stored in a [`pandas.Categorical`](api/pandas.Categorical.md#pandas.Categorical)

| [`Categorical`](api/pandas.Categorical.md#pandas.Categorical)(values\[, categories, ordered, ...\]) | Represent a categorical variable in classic R / S-plus fashion. |
| --- | --- |

The alternative [`Categorical.from_codes()`](api/pandas.Categorical.from_codes.md#pandas.Categorical.from_codes) constructor can be used when you have the categories and integer codes already:

| [`Categorical.from_codes`](api/pandas.Categorical.from_codes.md#pandas.Categorical.from_codes)(codes\[, categories, ...\]) | Make a Categorical type from codes and categories or dtype. |
| --- | --- |

The dtype information is available on the [`Categorical`](api/pandas.Categorical.md#pandas.Categorical)

| [`Categorical.dtype`](api/pandas.Categorical.dtype.md#pandas.Categorical.dtype) | The `CategoricalDtype` for this instance. |
| --- | --- |
| [`Categorical.categories`](api/pandas.Categorical.categories.md#pandas.Categorical.categories) | The categories of this categorical. |
| [`Categorical.ordered`](api/pandas.Categorical.ordered.md#pandas.Categorical.ordered) | Whether the categories have an ordered relationship. |
| [`Categorical.codes`](api/pandas.Categorical.codes.md#pandas.Categorical.codes) | The category codes of this categorical index. |

`np.asarray(categorical)` works by implementing the array interface. Be aware, that this converts the [`Categorical`](api/pandas.Categorical.md#pandas.Categorical) back to a NumPy array, so categories and order information is not preserved!

| [`Categorical.__array__`](api/pandas.Categorical.__array__.md#pandas.Categorical.__array__)(\[dtype, copy\]) | The numpy array interface. |
| --- | --- |

A [`Categorical`](api/pandas.Categorical.md#pandas.Categorical) can be stored in a [`Series`](api/pandas.Series.md#pandas.Series) or [`DataFrame`](api/pandas.DataFrame.md#pandas.DataFrame). To create a Series of dtype `category`, use `cat = s.astype(dtype)` or `Series(..., dtype=dtype)` where `dtype` is either

- the string `'category'`
- an instance of [`CategoricalDtype`](api/pandas.CategoricalDtype.md#pandas.CategoricalDtype).

If the [`Series`](api/pandas.Series.md#pandas.Series) is of dtype [`CategoricalDtype`](api/pandas.CategoricalDtype.md#pandas.CategoricalDtype), `Series.cat` can be used to change the categorical data. See [Categorical accessor](series.md#api-series-cat) for more.

### Sparse

Data where a single value is repeated many times (e.g. `0` or `NaN`) may be stored efficiently as a [`arrays.SparseArray`](api/pandas.arrays.SparseArray.md#pandas.arrays.SparseArray).

| [`arrays.SparseArray`](api/pandas.arrays.SparseArray.md#pandas.arrays.SparseArray)(data\[, sparse_index, ...\]) | An ExtensionArray for storing sparse data. |
| --- | --- |

| [`SparseDtype`](api/pandas.SparseDtype.md#pandas.SparseDtype)(\[dtype, fill_value\]) | Dtype for data stored in `SparseArray`. |
| --- | --- |

The `Series.sparse` accessor may be used to access sparse-specific attributes and methods if the [`Series`](api/pandas.Series.md#pandas.Series) contains sparse values. See [Sparse accessor](series.md#api-series-sparse) and [the user guide](../user_guide/sparse.md#sparse) for more.

### Strings

When working with text data, where each valid element is a string or missing, we recommend using [`StringDtype`](api/pandas.StringDtype.md#pandas.StringDtype) (with the alias `"string"`).

| [`arrays.StringArray`](api/pandas.arrays.StringArray.md#pandas.arrays.StringArray)(values\[, copy\]) | Extension array for string data. |
| --- | --- |
| [`arrays.ArrowStringArray`](api/pandas.arrays.ArrowStringArray.md#pandas.arrays.ArrowStringArray)(values) | Extension array for string data in a `pyarrow.ChunkedArray`. |

| [`StringDtype`](api/pandas.StringDtype.md#pandas.StringDtype)(\[storage, na_value\]) | Extension dtype for string data. |
| --- | --- |

The `Series.str` accessor is available for [`Series`](api/pandas.Series.md#pandas.Series) backed by a [`arrays.StringArray`](api/pandas.arrays.StringArray.md#pandas.arrays.StringArray). See [String handling](series.md#api-series-str) for more.

### Nullable Boolean

The boolean dtype (with the alias `"boolean"`) provides support for storing boolean data (`True`, `False`) with missing values, which is not possible with a bool [`numpy.ndarray`](https://numpy.org/doc/stable/reference/generated/numpy.ndarray.html#numpy.ndarray).

| [`arrays.BooleanArray`](api/pandas.arrays.BooleanArray.md#pandas.arrays.BooleanArray)(values, mask\[, copy\]) | Array of boolean (True/False) data with missing values. |
| --- | --- |

| [`BooleanDtype`](api/pandas.BooleanDtype.md#pandas.BooleanDtype)() | Extension dtype for boolean data. |
| --- | --- |

## Utilities

### Constructors

| [`api.types.union_categoricals`](api/pandas.api.types.union_categoricals.md#pandas.api.types.union_categoricals)(to_union\[, ...\]) | Combine list-like of Categorical-like, unioning categories. |
| --- | --- |
| [`api.types.infer_dtype`](api/pandas.api.types.infer_dtype.md#pandas.api.types.infer_dtype)(value\[, skipna\]) | Return a string label of the type of a scalar or list-like of values. |
| [`api.types.pandas_dtype`](api/pandas.api.types.pandas_dtype.md#pandas.api.types.pandas_dtype)(dtype) | Convert input into a pandas only dtype object or a numpy dtype object. |

#### Data type introspection

| [`api.types.is_any_real_numeric_dtype`](api/pandas.api.types.is_any_real_numeric_dtype.md#pandas.api.types.is_any_real_numeric_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of a real number dtype. |
| --- | --- |
| [`api.types.is_bool_dtype`](api/pandas.api.types.is_bool_dtype.md#pandas.api.types.is_bool_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of a boolean dtype. |
| [`api.types.is_categorical_dtype`](api/pandas.api.types.is_categorical_dtype.md#pandas.api.types.is_categorical_dtype)(arr_or_dtype) | (DEPRECATED) Check whether an array-like or dtype is of the Categorical dtype. |
| [`api.types.is_complex_dtype`](api/pandas.api.types.is_complex_dtype.md#pandas.api.types.is_complex_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of a complex dtype. |
| [`api.types.is_datetime64_any_dtype`](api/pandas.api.types.is_datetime64_any_dtype.md#pandas.api.types.is_datetime64_any_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of the datetime64 dtype. |
| [`api.types.is_datetime64_dtype`](api/pandas.api.types.is_datetime64_dtype.md#pandas.api.types.is_datetime64_dtype)(arr_or_dtype) | Check whether an array-like or dtype is of the datetime64 dtype. |
| [`api.types.is_datetime64_ns_dtype`](api/pandas.api.types.is_datetime64_ns_dtype.md#pandas.api.types.is_datetime64_ns_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of the datetime64\[ns\] dtype. |
| [`api.types.is_datetime64tz_dtype`](api/pandas.api.types.is_datetime64tz_dtype.md#pandas.api.types.is_datetime64tz_dtype)(arr_or_dtype) | (DEPRECATED) Check whether an array-like or dtype is of a DatetimeTZDtype dtype. |
| [`api.types.is_extension_array_dtype`](api/pandas.api.types.is_extension_array_dtype.md#pandas.api.types.is_extension_array_dtype)(arr_or_dtype) | Check if an object is a pandas extension array type. |
| [`api.types.is_float_dtype`](api/pandas.api.types.is_float_dtype.md#pandas.api.types.is_float_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of a float dtype. |
| [`api.types.is_int64_dtype`](api/pandas.api.types.is_int64_dtype.md#pandas.api.types.is_int64_dtype)(arr_or_dtype) | (DEPRECATED) Check whether the provided array or dtype is of the int64 dtype. |
| [`api.types.is_integer_dtype`](api/pandas.api.types.is_integer_dtype.md#pandas.api.types.is_integer_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of an integer dtype. |
| [`api.types.is_interval_dtype`](api/pandas.api.types.is_interval_dtype.md#pandas.api.types.is_interval_dtype)(arr_or_dtype) | (DEPRECATED) Check whether an array-like or dtype is of the Interval dtype. |
| [`api.types.is_numeric_dtype`](api/pandas.api.types.is_numeric_dtype.md#pandas.api.types.is_numeric_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of a numeric dtype. |
| [`api.types.is_object_dtype`](api/pandas.api.types.is_object_dtype.md#pandas.api.types.is_object_dtype)(arr_or_dtype) | Check whether an array-like or dtype is of the object dtype. |
| [`api.types.is_period_dtype`](api/pandas.api.types.is_period_dtype.md#pandas.api.types.is_period_dtype)(arr_or_dtype) | (DEPRECATED) Check whether an array-like or dtype is of the Period dtype. |
| [`api.types.is_signed_integer_dtype`](api/pandas.api.types.is_signed_integer_dtype.md#pandas.api.types.is_signed_integer_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of a signed integer dtype. |
| [`api.types.is_string_dtype`](api/pandas.api.types.is_string_dtype.md#pandas.api.types.is_string_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of the string dtype. |
| [`api.types.is_timedelta64_dtype`](api/pandas.api.types.is_timedelta64_dtype.md#pandas.api.types.is_timedelta64_dtype)(arr_or_dtype) | Check whether an array-like or dtype is of the timedelta64 dtype. |
| [`api.types.is_timedelta64_ns_dtype`](api/pandas.api.types.is_timedelta64_ns_dtype.md#pandas.api.types.is_timedelta64_ns_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of the timedelta64\[ns\] dtype. |
| [`api.types.is_unsigned_integer_dtype`](api/pandas.api.types.is_unsigned_integer_dtype.md#pandas.api.types.is_unsigned_integer_dtype)(arr_or_dtype) | Check whether the provided array or dtype is of an unsigned integer dtype. |
| [`api.types.is_sparse`](api/pandas.api.types.is_sparse.md#pandas.api.types.is_sparse)(arr) | (DEPRECATED) Check whether an array-like is a 1-D pandas sparse array. |

#### Iterable introspection

| [`api.types.is_dict_like`](api/pandas.api.types.is_dict_like.md#pandas.api.types.is_dict_like)(obj) | Check if the object is dict-like. |
| --- | --- |
| [`api.types.is_file_like`](api/pandas.api.types.is_file_like.md#pandas.api.types.is_file_like)(obj) | Check if the object is a file-like object. |
| [`api.types.is_list_like`](api/pandas.api.types.is_list_like.md#pandas.api.types.is_list_like)(obj\[, allow_sets\]) | Check if the object is list-like. |
| [`api.types.is_named_tuple`](api/pandas.api.types.is_named_tuple.md#pandas.api.types.is_named_tuple)(obj) | Check if the object is a named tuple. |
| [`api.types.is_iterator`](api/pandas.api.types.is_iterator.md#pandas.api.types.is_iterator)(obj) | Check if the object is an iterator. |

#### Scalar introspection

| [`api.types.is_bool`](api/pandas.api.types.is_bool.md#pandas.api.types.is_bool)(obj) | Return True if given object is boolean. |
| --- | --- |
| [`api.types.is_complex`](api/pandas.api.types.is_complex.md#pandas.api.types.is_complex)(obj) | Return True if given object is complex. |
| [`api.types.is_float`](api/pandas.api.types.is_float.md#pandas.api.types.is_float)(obj) | Return True if given object is float. |
| [`api.types.is_hashable`](api/pandas.api.types.is_hashable.md#pandas.api.types.is_hashable)(obj) | Return True if hash(obj) will succeed, False otherwise. |
| [`api.types.is_integer`](api/pandas.api.types.is_integer.md#pandas.api.types.is_integer)(obj) | Return True if given object is integer. |
| [`api.types.is_interval`](api/pandas.api.types.is_interval.md#pandas.api.types.is_interval)(obj) |  |
| [`api.types.is_number`](api/pandas.api.types.is_number.md#pandas.api.types.is_number)(obj) | Check if the object is a number. |
| [`api.types.is_re`](api/pandas.api.types.is_re.md#pandas.api.types.is_re)(obj) | Check if the object is a regex pattern instance. |
| [`api.types.is_re_compilable`](api/pandas.api.types.is_re_compilable.md#pandas.api.types.is_re_compilable)(obj) | Check if the object can be compiled into a regex pattern instance. |
| [`api.types.is_scalar`](api/pandas.api.types.is_scalar.md#pandas.api.types.is_scalar)(val) | Return True if given object is scalar. |
