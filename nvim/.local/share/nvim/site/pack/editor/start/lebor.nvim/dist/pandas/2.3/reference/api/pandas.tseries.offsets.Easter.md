[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.Easter

# pandas.tseries.offsets.Easter

## `class pandas.tseries.offsets.Easter`

DateOffset for the Easter holiday using logic defined in dateutil.

Right now uses the revised method which is valid in years 1583-4099.

**Parameters:**

**n** : int, default 1

The number of years represented.

**normalize** : bool, default False

Normalize start/end dates to midnight before generating date range.

> **See also**
>
> **[`DateOffset`](pandas.tseries.offsets.DateOffset.md#pandas.tseries.offsets.DateOffset)**
>
> Standard kind of date increment.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> ts + pd.offsets.Easter()
Timestamp('2022-04-17 00:00:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`freqstr`](pandas.tseries.offsets.Easter.freqstr.md#pandas.tseries.offsets.Easter.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.Easter.kwds.md#pandas.tseries.offsets.Easter.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.Easter.n.md#pandas.tseries.offsets.Easter.n) |  |
| [`name`](pandas.tseries.offsets.Easter.name.md#pandas.tseries.offsets.Easter.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.Easter.nanos.md#pandas.tseries.offsets.Easter.nanos) |  |
| [`normalize`](pandas.tseries.offsets.Easter.normalize.md#pandas.tseries.offsets.Easter.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.Easter.rule_code.md#pandas.tseries.offsets.Easter.rule_code) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.Easter.copy.md#pandas.tseries.offsets.Easter.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.Easter.is_anchored.md#pandas.tseries.offsets.Easter.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.Easter.is_month_end.md#pandas.tseries.offsets.Easter.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.Easter.is_month_start.md#pandas.tseries.offsets.Easter.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.Easter.is_on_offset.md#pandas.tseries.offsets.Easter.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.Easter.is_quarter_end.md#pandas.tseries.offsets.Easter.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.Easter.is_quarter_start.md#pandas.tseries.offsets.Easter.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.Easter.is_year_end.md#pandas.tseries.offsets.Easter.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.Easter.is_year_start.md#pandas.tseries.offsets.Easter.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
