[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.LastWeekOfMonth

# pandas.tseries.offsets.LastWeekOfMonth

## `class pandas.tseries.offsets.LastWeekOfMonth`

Describes monthly dates in last week of month.

For example “the last Tuesday of each month”.

**Parameters:**

**n** : int, default 1

The number of months represented.

**normalize** : bool, default False

Normalize start/end dates to midnight before generating date range.

**weekday** : int {0, 1, …, 6}, default 0

A specific integer for the day of the week.

- 0 is Monday
- 1 is Tuesday
- 2 is Wednesday
- 3 is Thursday
- 4 is Friday
- 5 is Saturday
- 6 is Sunday.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> ts + pd.offsets.LastWeekOfMonth()
Timestamp('2022-01-31 00:00:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`freqstr`](pandas.tseries.offsets.LastWeekOfMonth.freqstr.md#pandas.tseries.offsets.LastWeekOfMonth.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.LastWeekOfMonth.kwds.md#pandas.tseries.offsets.LastWeekOfMonth.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.LastWeekOfMonth.n.md#pandas.tseries.offsets.LastWeekOfMonth.n) |  |
| [`name`](pandas.tseries.offsets.LastWeekOfMonth.name.md#pandas.tseries.offsets.LastWeekOfMonth.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.LastWeekOfMonth.nanos.md#pandas.tseries.offsets.LastWeekOfMonth.nanos) |  |
| [`normalize`](pandas.tseries.offsets.LastWeekOfMonth.normalize.md#pandas.tseries.offsets.LastWeekOfMonth.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.LastWeekOfMonth.rule_code.md#pandas.tseries.offsets.LastWeekOfMonth.rule_code) |  |
| [`week`](pandas.tseries.offsets.LastWeekOfMonth.week.md#pandas.tseries.offsets.LastWeekOfMonth.week) |  |
| [`weekday`](pandas.tseries.offsets.LastWeekOfMonth.weekday.md#pandas.tseries.offsets.LastWeekOfMonth.weekday) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.LastWeekOfMonth.copy.md#pandas.tseries.offsets.LastWeekOfMonth.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.LastWeekOfMonth.is_anchored.md#pandas.tseries.offsets.LastWeekOfMonth.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.LastWeekOfMonth.is_month_end.md#pandas.tseries.offsets.LastWeekOfMonth.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.LastWeekOfMonth.is_month_start.md#pandas.tseries.offsets.LastWeekOfMonth.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.LastWeekOfMonth.is_on_offset.md#pandas.tseries.offsets.LastWeekOfMonth.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.LastWeekOfMonth.is_quarter_end.md#pandas.tseries.offsets.LastWeekOfMonth.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.LastWeekOfMonth.is_quarter_start.md#pandas.tseries.offsets.LastWeekOfMonth.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.LastWeekOfMonth.is_year_end.md#pandas.tseries.offsets.LastWeekOfMonth.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.LastWeekOfMonth.is_year_start.md#pandas.tseries.offsets.LastWeekOfMonth.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
