[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.Week

# pandas.tseries.offsets.Week

## `class pandas.tseries.offsets.Week`

Weekly offset.

**Parameters:**

**n** : int, default 1

The number of weeks represented.

**normalize** : bool, default False

Normalize start/end dates to midnight before generating date range.

**weekday** : int or None, default None

Always generate specific day of week. 0 for Monday and 6 for Sunday.

> **See also**
>
> **`pd.tseries.offsets.WeekOfMonth`**
>
> Describes monthly dates like, the Tuesday of the 2nd week of each month.

**Examples**

```python
>>> date_object = pd.Timestamp("2023-01-13")
>>> date_object
Timestamp('2023-01-13 00:00:00')
```

```python
>>> date_plus_one_week = date_object + pd.tseries.offsets.Week(n=1)
>>> date_plus_one_week
Timestamp('2023-01-20 00:00:00')
```

```python
>>> date_next_monday = date_object + pd.tseries.offsets.Week(weekday=0)
>>> date_next_monday
Timestamp('2023-01-16 00:00:00')
```

```python
>>> date_next_sunday = date_object + pd.tseries.offsets.Week(weekday=6)
>>> date_next_sunday
Timestamp('2023-01-15 00:00:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`freqstr`](pandas.tseries.offsets.Week.freqstr.md#pandas.tseries.offsets.Week.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.Week.kwds.md#pandas.tseries.offsets.Week.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.Week.n.md#pandas.tseries.offsets.Week.n) |  |
| [`name`](pandas.tseries.offsets.Week.name.md#pandas.tseries.offsets.Week.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.Week.nanos.md#pandas.tseries.offsets.Week.nanos) |  |
| [`normalize`](pandas.tseries.offsets.Week.normalize.md#pandas.tseries.offsets.Week.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.Week.rule_code.md#pandas.tseries.offsets.Week.rule_code) |  |
| [`weekday`](pandas.tseries.offsets.Week.weekday.md#pandas.tseries.offsets.Week.weekday) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.Week.copy.md#pandas.tseries.offsets.Week.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.Week.is_anchored.md#pandas.tseries.offsets.Week.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.Week.is_month_end.md#pandas.tseries.offsets.Week.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.Week.is_month_start.md#pandas.tseries.offsets.Week.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.Week.is_on_offset.md#pandas.tseries.offsets.Week.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.Week.is_quarter_end.md#pandas.tseries.offsets.Week.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.Week.is_quarter_start.md#pandas.tseries.offsets.Week.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.Week.is_year_end.md#pandas.tseries.offsets.Week.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.Week.is_year_start.md#pandas.tseries.offsets.Week.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
