[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timedelta

# pandas.Timedelta

## `class pandas.Timedelta(value=<object object>, unit=None, **kwargs)`

Represents a duration, the difference between two dates or times.

Timedelta is the pandas equivalent of python’s `datetime.timedelta` and is interchangeable with it in most cases.

**Parameters:**

**value** : Timedelta, timedelta, np.timedelta64, str, or int

**unit** : str, default ‘ns’

Denote the unit of the input, if input is an integer.

Possible values:

- ‘W’, or ‘D’
- ‘days’, or ‘day’
- ‘hours’, ‘hour’, ‘hr’, or ‘h’
- ‘minutes’, ‘minute’, ‘min’, or ‘m’
- ‘seconds’, ‘second’, ‘sec’, or ‘s’
- ‘milliseconds’, ‘millisecond’, ‘millis’, ‘milli’, or ‘ms’
- ‘microseconds’, ‘microsecond’, ‘micros’, ‘micro’, or ‘us’
- ‘nanoseconds’, ‘nanosecond’, ‘nanos’, ‘nano’, or ‘ns’.

*Deprecated since version 2.2.0:* Values *H*, *T*, *S*, *L*, *U*, and *N* are deprecated in favour of the values *h*, *min*, *s*, *ms*, *us*, and *ns*.

**\*\*kwargs**

Available kwargs: {days, seconds, microseconds, milliseconds, minutes, hours, weeks}. Values for construction in compat with datetime.timedelta. Numpy ints and floats will be coerced to python ints and floats.

**Notes**

The constructor may take in either both values of value and unit or kwargs as above. Either one of them must be used during initialization

The `.value` attribute is always in ns.

If the precision is higher than nanoseconds, the precision of the duration is truncated to nanoseconds.

**Examples**

Here we initialize Timedelta object with both value and unit

```python
>>> td = pd.Timedelta(1, "d")
>>> td
Timedelta('1 days 00:00:00')
```

Here we initialize the Timedelta object with kwargs

```python
>>> td2 = pd.Timedelta(days=1)
>>> td2
Timedelta('1 days 00:00:00')
```

We see that either way we get the same result

**Attributes**

| [`asm8`](pandas.Timedelta.asm8.md#pandas.Timedelta.asm8) | Return a numpy timedelta64 array scalar view. |
| --- | --- |
| [`components`](pandas.Timedelta.components.md#pandas.Timedelta.components) | Return a components namedtuple-like. |
| [`days`](pandas.Timedelta.days.md#pandas.Timedelta.days) | Returns the days of the timedelta. |
| [`max`](pandas.Timedelta.max.md#pandas.Timedelta.max) |  |
| [`microseconds`](pandas.Timedelta.microseconds.md#pandas.Timedelta.microseconds) |  |
| [`min`](pandas.Timedelta.min.md#pandas.Timedelta.min) |  |
| [`nanoseconds`](pandas.Timedelta.nanoseconds.md#pandas.Timedelta.nanoseconds) | Return the number of nanoseconds (n), where 0 <= n < 1 microsecond. |
| [`resolution`](pandas.Timedelta.resolution.md#pandas.Timedelta.resolution) |  |
| `resolution_string` | Return a string representing the lowest timedelta resolution. |
| [`seconds`](pandas.Timedelta.seconds.md#pandas.Timedelta.seconds) | Return the total hours, minutes, and seconds of the timedelta as seconds. |
| [`unit`](pandas.Timedelta.unit.md#pandas.Timedelta.unit) |  |
| [`value`](pandas.Timedelta.value.md#pandas.Timedelta.value) |  |

**Methods**

| [`as_unit`](pandas.Timedelta.as_unit.md#pandas.Timedelta.as_unit)(unit\[, round_ok\]) | Convert the underlying int64 representation to the given unit. |
| --- | --- |
| [`ceil`](pandas.Timedelta.ceil.md#pandas.Timedelta.ceil)(freq) | Return a new Timedelta ceiled to this resolution. |
| [`floor`](pandas.Timedelta.floor.md#pandas.Timedelta.floor)(freq) | Return a new Timedelta floored to this resolution. |
| [`isoformat`](pandas.Timedelta.isoformat.md#pandas.Timedelta.isoformat)() | Format the Timedelta as ISO 8601 Duration. |
| [`round`](pandas.Timedelta.round.md#pandas.Timedelta.round)(freq) | Round the Timedelta to the specified resolution. |
| [`to_numpy`](pandas.Timedelta.to_numpy.md#pandas.Timedelta.to_numpy)(\[dtype, copy\]) | Convert the Timedelta to a NumPy timedelta64. |
| [`to_pytimedelta`](pandas.Timedelta.to_pytimedelta.md#pandas.Timedelta.to_pytimedelta)() | Convert a pandas Timedelta object into a python `datetime.timedelta` object. |
| [`to_timedelta64`](pandas.Timedelta.to_timedelta64.md#pandas.Timedelta.to_timedelta64)() | Return a numpy.timedelta64 object with 'ns' precision. |
| [`total_seconds`](pandas.Timedelta.total_seconds.md#pandas.Timedelta.total_seconds)() | Total seconds in the duration. |
| [`view`](pandas.Timedelta.view.md#pandas.Timedelta.view)(dtype) | Array view compatibility. |
