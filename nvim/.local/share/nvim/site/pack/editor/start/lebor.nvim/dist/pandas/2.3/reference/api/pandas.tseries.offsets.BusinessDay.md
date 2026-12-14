[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.BusinessDay

# pandas.tseries.offsets.BusinessDay

## `class pandas.tseries.offsets.BusinessDay`

DateOffset subclass representing possibly n business days.

**Parameters:**

**n** : int, default 1

The number of days represented.

**normalize** : bool, default False

Normalize start/end dates to midnight.

**offset** : timedelta, default timedelta(0)

Time offset to apply.

**Examples**

You can use the parameter `n` to represent a shift of n business days.

```python
>>> ts = pd.Timestamp(2022, 12, 9, 15)
>>> ts.strftime('%a %d %b %Y %H:%M')
'Fri 09 Dec 2022 15:00'
>>> (ts + pd.offsets.BusinessDay(n=5)).strftime('%a %d %b %Y %H:%M')
'Fri 16 Dec 2022 15:00'
```

Passing the parameter `normalize` equal to True, you shift the start of the next business day to midnight.

```python
>>> ts = pd.Timestamp(2022, 12, 9, 15)
>>> ts + pd.offsets.BusinessDay(normalize=True)
Timestamp('2022-12-12 00:00:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`calendar`](pandas.tseries.offsets.BusinessDay.calendar.md#pandas.tseries.offsets.BusinessDay.calendar) |  |
| [`freqstr`](pandas.tseries.offsets.BusinessDay.freqstr.md#pandas.tseries.offsets.BusinessDay.freqstr) | Return a string representing the frequency. |
| [`holidays`](pandas.tseries.offsets.BusinessDay.holidays.md#pandas.tseries.offsets.BusinessDay.holidays) |  |
| [`kwds`](pandas.tseries.offsets.BusinessDay.kwds.md#pandas.tseries.offsets.BusinessDay.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.BusinessDay.n.md#pandas.tseries.offsets.BusinessDay.n) |  |
| [`name`](pandas.tseries.offsets.BusinessDay.name.md#pandas.tseries.offsets.BusinessDay.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.BusinessDay.nanos.md#pandas.tseries.offsets.BusinessDay.nanos) |  |
| [`normalize`](pandas.tseries.offsets.BusinessDay.normalize.md#pandas.tseries.offsets.BusinessDay.normalize) |  |
| `offset` | Alias for self.\_offset. |
| [`rule_code`](pandas.tseries.offsets.BusinessDay.rule_code.md#pandas.tseries.offsets.BusinessDay.rule_code) |  |
| [`weekmask`](pandas.tseries.offsets.BusinessDay.weekmask.md#pandas.tseries.offsets.BusinessDay.weekmask) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.BusinessDay.copy.md#pandas.tseries.offsets.BusinessDay.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.BusinessDay.is_anchored.md#pandas.tseries.offsets.BusinessDay.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.BusinessDay.is_month_end.md#pandas.tseries.offsets.BusinessDay.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.BusinessDay.is_month_start.md#pandas.tseries.offsets.BusinessDay.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.BusinessDay.is_on_offset.md#pandas.tseries.offsets.BusinessDay.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.BusinessDay.is_quarter_end.md#pandas.tseries.offsets.BusinessDay.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.BusinessDay.is_quarter_start.md#pandas.tseries.offsets.BusinessDay.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.BusinessDay.is_year_end.md#pandas.tseries.offsets.BusinessDay.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.BusinessDay.is_year_start.md#pandas.tseries.offsets.BusinessDay.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
