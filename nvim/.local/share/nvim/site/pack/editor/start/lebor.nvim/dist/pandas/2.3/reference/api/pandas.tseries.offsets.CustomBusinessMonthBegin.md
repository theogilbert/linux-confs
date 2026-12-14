[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.CustomBusinessMonthBegin

# pandas.tseries.offsets.CustomBusinessMonthBegin

## `class pandas.tseries.offsets.CustomBusinessMonthBegin`

DateOffset subclass representing custom business month(s).

Increments between beginning of month dates.

**Parameters:**

**n** : int, default 1

The number of months represented.

**normalize** : bool, default False

Normalize start dates to midnight before generating date range.

**weekmask** : str, Default ‘Mon Tue Wed Thu Fri’

Weekmask of valid business days, passed to `numpy.busdaycalendar`.

**holidays** : list

List/array of dates to exclude from the set of valid business days, passed to `numpy.busdaycalendar`.

**calendar** : np.busdaycalendar

Calendar to integrate.

**offset** : timedelta, default timedelta(0)

Time offset to apply.

> **See also**
>
> **[`DateOffset`](pandas.tseries.offsets.DateOffset.md#pandas.tseries.offsets.DateOffset)**
>
> Standard kind of date increment.

**Examples**

In the example below we use the default parameters.

```python
>>> ts = pd.Timestamp(2022, 8, 5)
>>> ts + pd.offsets.CustomBusinessMonthBegin()
Timestamp('2022-09-01 00:00:00')
```

Custom business month start can be specified by `weekmask` parameter. To convert the returned datetime object to its string representation the function strftime() is used in the next example.

```python
>>> import datetime as dt
>>> freq = pd.offsets.CustomBusinessMonthBegin(weekmask="Wed Thu")
>>> pd.date_range(dt.datetime(2022, 7, 10), dt.datetime(2022, 12, 18),
...               freq=freq).strftime('%a %d %b %Y %H:%M')
Index(['Wed 03 Aug 2022 00:00', 'Thu 01 Sep 2022 00:00',
       'Wed 05 Oct 2022 00:00', 'Wed 02 Nov 2022 00:00',
       'Thu 01 Dec 2022 00:00'],
       dtype='object')
```

Using NumPy business day calendar you can define custom holidays.

```python
>>> import datetime as dt
>>> bdc = np.busdaycalendar(holidays=['2022-08-01', '2022-09-30',
...                                   '2022-10-31', '2022-11-01'])
>>> freq = pd.offsets.CustomBusinessMonthBegin(calendar=bdc)
>>> pd.date_range(dt.datetime(2022, 7, 10), dt.datetime(2022, 11, 10), freq=freq)
DatetimeIndex(['2022-08-02', '2022-09-01', '2022-10-03', '2022-11-02'],
               dtype='datetime64[ns]', freq='CBMS')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`calendar`](pandas.tseries.offsets.CustomBusinessMonthBegin.calendar.md#pandas.tseries.offsets.CustomBusinessMonthBegin.calendar) |  |
| `cbday_roll` | Define default roll function to be called in apply method. |
| [`freqstr`](pandas.tseries.offsets.CustomBusinessMonthBegin.freqstr.md#pandas.tseries.offsets.CustomBusinessMonthBegin.freqstr) | Return a string representing the frequency. |
| [`holidays`](pandas.tseries.offsets.CustomBusinessMonthBegin.holidays.md#pandas.tseries.offsets.CustomBusinessMonthBegin.holidays) |  |
| [`kwds`](pandas.tseries.offsets.CustomBusinessMonthBegin.kwds.md#pandas.tseries.offsets.CustomBusinessMonthBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`m_offset`](pandas.tseries.offsets.CustomBusinessMonthBegin.m_offset.md#pandas.tseries.offsets.CustomBusinessMonthBegin.m_offset) |  |
| `month_roll` | Define default roll function to be called in apply method. |
| [`n`](pandas.tseries.offsets.CustomBusinessMonthBegin.n.md#pandas.tseries.offsets.CustomBusinessMonthBegin.n) |  |
| [`name`](pandas.tseries.offsets.CustomBusinessMonthBegin.name.md#pandas.tseries.offsets.CustomBusinessMonthBegin.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.CustomBusinessMonthBegin.nanos.md#pandas.tseries.offsets.CustomBusinessMonthBegin.nanos) |  |
| [`normalize`](pandas.tseries.offsets.CustomBusinessMonthBegin.normalize.md#pandas.tseries.offsets.CustomBusinessMonthBegin.normalize) |  |
| `offset` | Alias for self.\_offset. |
| [`rule_code`](pandas.tseries.offsets.CustomBusinessMonthBegin.rule_code.md#pandas.tseries.offsets.CustomBusinessMonthBegin.rule_code) |  |
| [`weekmask`](pandas.tseries.offsets.CustomBusinessMonthBegin.weekmask.md#pandas.tseries.offsets.CustomBusinessMonthBegin.weekmask) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.CustomBusinessMonthBegin.copy.md#pandas.tseries.offsets.CustomBusinessMonthBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.CustomBusinessMonthBegin.is_anchored.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.CustomBusinessMonthBegin.is_month_end.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.CustomBusinessMonthBegin.is_month_start.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.CustomBusinessMonthBegin.is_on_offset.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.CustomBusinessMonthBegin.is_quarter_end.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.CustomBusinessMonthBegin.is_quarter_start.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.CustomBusinessMonthBegin.is_year_end.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.CustomBusinessMonthBegin.is_year_start.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
