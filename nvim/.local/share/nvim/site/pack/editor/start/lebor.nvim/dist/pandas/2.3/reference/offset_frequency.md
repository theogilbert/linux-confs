[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » Date offsets

# Date offsets

## DateOffset

| [`DateOffset`](api/pandas.tseries.offsets.DateOffset.md#pandas.tseries.offsets.DateOffset) | Standard kind of date increment used for a date range. |
| --- | --- |

### Properties

| [`DateOffset.freqstr`](api/pandas.tseries.offsets.DateOffset.freqstr.md#pandas.tseries.offsets.DateOffset.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`DateOffset.kwds`](api/pandas.tseries.offsets.DateOffset.kwds.md#pandas.tseries.offsets.DateOffset.kwds) | Return a dict of extra parameters for the offset. |
| [`DateOffset.name`](api/pandas.tseries.offsets.DateOffset.name.md#pandas.tseries.offsets.DateOffset.name) | Return a string representing the base frequency. |
| [`DateOffset.nanos`](api/pandas.tseries.offsets.DateOffset.nanos.md#pandas.tseries.offsets.DateOffset.nanos) |  |
| [`DateOffset.normalize`](api/pandas.tseries.offsets.DateOffset.normalize.md#pandas.tseries.offsets.DateOffset.normalize) |  |
| [`DateOffset.rule_code`](api/pandas.tseries.offsets.DateOffset.rule_code.md#pandas.tseries.offsets.DateOffset.rule_code) |  |
| [`DateOffset.n`](api/pandas.tseries.offsets.DateOffset.n.md#pandas.tseries.offsets.DateOffset.n) |  |
| [`DateOffset.is_month_start`](api/pandas.tseries.offsets.DateOffset.is_month_start.md#pandas.tseries.offsets.DateOffset.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`DateOffset.is_month_end`](api/pandas.tseries.offsets.DateOffset.is_month_end.md#pandas.tseries.offsets.DateOffset.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |

### Methods

| [`DateOffset.copy`](api/pandas.tseries.offsets.DateOffset.copy.md#pandas.tseries.offsets.DateOffset.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`DateOffset.is_anchored`](api/pandas.tseries.offsets.DateOffset.is_anchored.md#pandas.tseries.offsets.DateOffset.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`DateOffset.is_on_offset`](api/pandas.tseries.offsets.DateOffset.is_on_offset.md#pandas.tseries.offsets.DateOffset.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`DateOffset.is_month_start`](api/pandas.tseries.offsets.DateOffset.is_month_start.md#pandas.tseries.offsets.DateOffset.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`DateOffset.is_month_end`](api/pandas.tseries.offsets.DateOffset.is_month_end.md#pandas.tseries.offsets.DateOffset.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`DateOffset.is_quarter_start`](api/pandas.tseries.offsets.DateOffset.is_quarter_start.md#pandas.tseries.offsets.DateOffset.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`DateOffset.is_quarter_end`](api/pandas.tseries.offsets.DateOffset.is_quarter_end.md#pandas.tseries.offsets.DateOffset.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`DateOffset.is_year_start`](api/pandas.tseries.offsets.DateOffset.is_year_start.md#pandas.tseries.offsets.DateOffset.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`DateOffset.is_year_end`](api/pandas.tseries.offsets.DateOffset.is_year_end.md#pandas.tseries.offsets.DateOffset.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## BusinessDay

| [`BusinessDay`](api/pandas.tseries.offsets.BusinessDay.md#pandas.tseries.offsets.BusinessDay) | DateOffset subclass representing possibly n business days. |
| --- | --- |

Alias:

| [`BDay`](api/pandas.tseries.offsets.BDay.md#pandas.tseries.offsets.BDay) | alias of [`BusinessDay`](api/pandas.tseries.offsets.BusinessDay.md#pandas.tseries.offsets.BusinessDay) |
| --- | --- |

### Properties

| [`BusinessDay.freqstr`](api/pandas.tseries.offsets.BusinessDay.freqstr.md#pandas.tseries.offsets.BusinessDay.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`BusinessDay.kwds`](api/pandas.tseries.offsets.BusinessDay.kwds.md#pandas.tseries.offsets.BusinessDay.kwds) | Return a dict of extra parameters for the offset. |
| [`BusinessDay.name`](api/pandas.tseries.offsets.BusinessDay.name.md#pandas.tseries.offsets.BusinessDay.name) | Return a string representing the base frequency. |
| [`BusinessDay.nanos`](api/pandas.tseries.offsets.BusinessDay.nanos.md#pandas.tseries.offsets.BusinessDay.nanos) |  |
| [`BusinessDay.normalize`](api/pandas.tseries.offsets.BusinessDay.normalize.md#pandas.tseries.offsets.BusinessDay.normalize) |  |
| [`BusinessDay.rule_code`](api/pandas.tseries.offsets.BusinessDay.rule_code.md#pandas.tseries.offsets.BusinessDay.rule_code) |  |
| [`BusinessDay.n`](api/pandas.tseries.offsets.BusinessDay.n.md#pandas.tseries.offsets.BusinessDay.n) |  |
| [`BusinessDay.weekmask`](api/pandas.tseries.offsets.BusinessDay.weekmask.md#pandas.tseries.offsets.BusinessDay.weekmask) |  |
| [`BusinessDay.holidays`](api/pandas.tseries.offsets.BusinessDay.holidays.md#pandas.tseries.offsets.BusinessDay.holidays) |  |
| [`BusinessDay.calendar`](api/pandas.tseries.offsets.BusinessDay.calendar.md#pandas.tseries.offsets.BusinessDay.calendar) |  |

### Methods

| [`BusinessDay.copy`](api/pandas.tseries.offsets.BusinessDay.copy.md#pandas.tseries.offsets.BusinessDay.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`BusinessDay.is_anchored`](api/pandas.tseries.offsets.BusinessDay.is_anchored.md#pandas.tseries.offsets.BusinessDay.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`BusinessDay.is_on_offset`](api/pandas.tseries.offsets.BusinessDay.is_on_offset.md#pandas.tseries.offsets.BusinessDay.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`BusinessDay.is_month_start`](api/pandas.tseries.offsets.BusinessDay.is_month_start.md#pandas.tseries.offsets.BusinessDay.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`BusinessDay.is_month_end`](api/pandas.tseries.offsets.BusinessDay.is_month_end.md#pandas.tseries.offsets.BusinessDay.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`BusinessDay.is_quarter_start`](api/pandas.tseries.offsets.BusinessDay.is_quarter_start.md#pandas.tseries.offsets.BusinessDay.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`BusinessDay.is_quarter_end`](api/pandas.tseries.offsets.BusinessDay.is_quarter_end.md#pandas.tseries.offsets.BusinessDay.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`BusinessDay.is_year_start`](api/pandas.tseries.offsets.BusinessDay.is_year_start.md#pandas.tseries.offsets.BusinessDay.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`BusinessDay.is_year_end`](api/pandas.tseries.offsets.BusinessDay.is_year_end.md#pandas.tseries.offsets.BusinessDay.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## BusinessHour

| [`BusinessHour`](api/pandas.tseries.offsets.BusinessHour.md#pandas.tseries.offsets.BusinessHour) | DateOffset subclass representing possibly n business hours. |
| --- | --- |

### Properties

| [`BusinessHour.freqstr`](api/pandas.tseries.offsets.BusinessHour.freqstr.md#pandas.tseries.offsets.BusinessHour.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`BusinessHour.kwds`](api/pandas.tseries.offsets.BusinessHour.kwds.md#pandas.tseries.offsets.BusinessHour.kwds) | Return a dict of extra parameters for the offset. |
| [`BusinessHour.name`](api/pandas.tseries.offsets.BusinessHour.name.md#pandas.tseries.offsets.BusinessHour.name) | Return a string representing the base frequency. |
| [`BusinessHour.nanos`](api/pandas.tseries.offsets.BusinessHour.nanos.md#pandas.tseries.offsets.BusinessHour.nanos) |  |
| [`BusinessHour.normalize`](api/pandas.tseries.offsets.BusinessHour.normalize.md#pandas.tseries.offsets.BusinessHour.normalize) |  |
| [`BusinessHour.rule_code`](api/pandas.tseries.offsets.BusinessHour.rule_code.md#pandas.tseries.offsets.BusinessHour.rule_code) |  |
| [`BusinessHour.n`](api/pandas.tseries.offsets.BusinessHour.n.md#pandas.tseries.offsets.BusinessHour.n) |  |
| [`BusinessHour.start`](api/pandas.tseries.offsets.BusinessHour.start.md#pandas.tseries.offsets.BusinessHour.start) |  |
| [`BusinessHour.end`](api/pandas.tseries.offsets.BusinessHour.end.md#pandas.tseries.offsets.BusinessHour.end) |  |
| [`BusinessHour.weekmask`](api/pandas.tseries.offsets.BusinessHour.weekmask.md#pandas.tseries.offsets.BusinessHour.weekmask) |  |
| [`BusinessHour.holidays`](api/pandas.tseries.offsets.BusinessHour.holidays.md#pandas.tseries.offsets.BusinessHour.holidays) |  |
| [`BusinessHour.calendar`](api/pandas.tseries.offsets.BusinessHour.calendar.md#pandas.tseries.offsets.BusinessHour.calendar) |  |

### Methods

| [`BusinessHour.copy`](api/pandas.tseries.offsets.BusinessHour.copy.md#pandas.tseries.offsets.BusinessHour.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`BusinessHour.is_anchored`](api/pandas.tseries.offsets.BusinessHour.is_anchored.md#pandas.tseries.offsets.BusinessHour.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`BusinessHour.is_on_offset`](api/pandas.tseries.offsets.BusinessHour.is_on_offset.md#pandas.tseries.offsets.BusinessHour.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`BusinessHour.is_month_start`](api/pandas.tseries.offsets.BusinessHour.is_month_start.md#pandas.tseries.offsets.BusinessHour.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`BusinessHour.is_month_end`](api/pandas.tseries.offsets.BusinessHour.is_month_end.md#pandas.tseries.offsets.BusinessHour.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`BusinessHour.is_quarter_start`](api/pandas.tseries.offsets.BusinessHour.is_quarter_start.md#pandas.tseries.offsets.BusinessHour.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`BusinessHour.is_quarter_end`](api/pandas.tseries.offsets.BusinessHour.is_quarter_end.md#pandas.tseries.offsets.BusinessHour.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`BusinessHour.is_year_start`](api/pandas.tseries.offsets.BusinessHour.is_year_start.md#pandas.tseries.offsets.BusinessHour.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`BusinessHour.is_year_end`](api/pandas.tseries.offsets.BusinessHour.is_year_end.md#pandas.tseries.offsets.BusinessHour.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## CustomBusinessDay

| [`CustomBusinessDay`](api/pandas.tseries.offsets.CustomBusinessDay.md#pandas.tseries.offsets.CustomBusinessDay) | DateOffset subclass representing possibly n custom business days. |
| --- | --- |

Alias:

| [`CDay`](api/pandas.tseries.offsets.CDay.md#pandas.tseries.offsets.CDay) | alias of [`CustomBusinessDay`](api/pandas.tseries.offsets.CustomBusinessDay.md#pandas.tseries.offsets.CustomBusinessDay) |
| --- | --- |

### Properties

| [`CustomBusinessDay.freqstr`](api/pandas.tseries.offsets.CustomBusinessDay.freqstr.md#pandas.tseries.offsets.CustomBusinessDay.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`CustomBusinessDay.kwds`](api/pandas.tseries.offsets.CustomBusinessDay.kwds.md#pandas.tseries.offsets.CustomBusinessDay.kwds) | Return a dict of extra parameters for the offset. |
| [`CustomBusinessDay.name`](api/pandas.tseries.offsets.CustomBusinessDay.name.md#pandas.tseries.offsets.CustomBusinessDay.name) | Return a string representing the base frequency. |
| [`CustomBusinessDay.nanos`](api/pandas.tseries.offsets.CustomBusinessDay.nanos.md#pandas.tseries.offsets.CustomBusinessDay.nanos) |  |
| [`CustomBusinessDay.normalize`](api/pandas.tseries.offsets.CustomBusinessDay.normalize.md#pandas.tseries.offsets.CustomBusinessDay.normalize) |  |
| [`CustomBusinessDay.rule_code`](api/pandas.tseries.offsets.CustomBusinessDay.rule_code.md#pandas.tseries.offsets.CustomBusinessDay.rule_code) |  |
| [`CustomBusinessDay.n`](api/pandas.tseries.offsets.CustomBusinessDay.n.md#pandas.tseries.offsets.CustomBusinessDay.n) |  |
| [`CustomBusinessDay.weekmask`](api/pandas.tseries.offsets.CustomBusinessDay.weekmask.md#pandas.tseries.offsets.CustomBusinessDay.weekmask) |  |
| [`CustomBusinessDay.calendar`](api/pandas.tseries.offsets.CustomBusinessDay.calendar.md#pandas.tseries.offsets.CustomBusinessDay.calendar) |  |
| [`CustomBusinessDay.holidays`](api/pandas.tseries.offsets.CustomBusinessDay.holidays.md#pandas.tseries.offsets.CustomBusinessDay.holidays) |  |

### Methods

| [`CustomBusinessDay.copy`](api/pandas.tseries.offsets.CustomBusinessDay.copy.md#pandas.tseries.offsets.CustomBusinessDay.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`CustomBusinessDay.is_anchored`](api/pandas.tseries.offsets.CustomBusinessDay.is_anchored.md#pandas.tseries.offsets.CustomBusinessDay.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`CustomBusinessDay.is_on_offset`](api/pandas.tseries.offsets.CustomBusinessDay.is_on_offset.md#pandas.tseries.offsets.CustomBusinessDay.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`CustomBusinessDay.is_month_start`](api/pandas.tseries.offsets.CustomBusinessDay.is_month_start.md#pandas.tseries.offsets.CustomBusinessDay.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`CustomBusinessDay.is_month_end`](api/pandas.tseries.offsets.CustomBusinessDay.is_month_end.md#pandas.tseries.offsets.CustomBusinessDay.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`CustomBusinessDay.is_quarter_start`](api/pandas.tseries.offsets.CustomBusinessDay.is_quarter_start.md#pandas.tseries.offsets.CustomBusinessDay.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`CustomBusinessDay.is_quarter_end`](api/pandas.tseries.offsets.CustomBusinessDay.is_quarter_end.md#pandas.tseries.offsets.CustomBusinessDay.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`CustomBusinessDay.is_year_start`](api/pandas.tseries.offsets.CustomBusinessDay.is_year_start.md#pandas.tseries.offsets.CustomBusinessDay.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`CustomBusinessDay.is_year_end`](api/pandas.tseries.offsets.CustomBusinessDay.is_year_end.md#pandas.tseries.offsets.CustomBusinessDay.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## CustomBusinessHour

| [`CustomBusinessHour`](api/pandas.tseries.offsets.CustomBusinessHour.md#pandas.tseries.offsets.CustomBusinessHour) | DateOffset subclass representing possibly n custom business days. |
| --- | --- |

### Properties

| [`CustomBusinessHour.freqstr`](api/pandas.tseries.offsets.CustomBusinessHour.freqstr.md#pandas.tseries.offsets.CustomBusinessHour.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`CustomBusinessHour.kwds`](api/pandas.tseries.offsets.CustomBusinessHour.kwds.md#pandas.tseries.offsets.CustomBusinessHour.kwds) | Return a dict of extra parameters for the offset. |
| [`CustomBusinessHour.name`](api/pandas.tseries.offsets.CustomBusinessHour.name.md#pandas.tseries.offsets.CustomBusinessHour.name) | Return a string representing the base frequency. |
| [`CustomBusinessHour.nanos`](api/pandas.tseries.offsets.CustomBusinessHour.nanos.md#pandas.tseries.offsets.CustomBusinessHour.nanos) |  |
| [`CustomBusinessHour.normalize`](api/pandas.tseries.offsets.CustomBusinessHour.normalize.md#pandas.tseries.offsets.CustomBusinessHour.normalize) |  |
| [`CustomBusinessHour.rule_code`](api/pandas.tseries.offsets.CustomBusinessHour.rule_code.md#pandas.tseries.offsets.CustomBusinessHour.rule_code) |  |
| [`CustomBusinessHour.n`](api/pandas.tseries.offsets.CustomBusinessHour.n.md#pandas.tseries.offsets.CustomBusinessHour.n) |  |
| [`CustomBusinessHour.weekmask`](api/pandas.tseries.offsets.CustomBusinessHour.weekmask.md#pandas.tseries.offsets.CustomBusinessHour.weekmask) |  |
| [`CustomBusinessHour.calendar`](api/pandas.tseries.offsets.CustomBusinessHour.calendar.md#pandas.tseries.offsets.CustomBusinessHour.calendar) |  |
| [`CustomBusinessHour.holidays`](api/pandas.tseries.offsets.CustomBusinessHour.holidays.md#pandas.tseries.offsets.CustomBusinessHour.holidays) |  |
| [`CustomBusinessHour.start`](api/pandas.tseries.offsets.CustomBusinessHour.start.md#pandas.tseries.offsets.CustomBusinessHour.start) |  |
| [`CustomBusinessHour.end`](api/pandas.tseries.offsets.CustomBusinessHour.end.md#pandas.tseries.offsets.CustomBusinessHour.end) |  |

### Methods

| [`CustomBusinessHour.copy`](api/pandas.tseries.offsets.CustomBusinessHour.copy.md#pandas.tseries.offsets.CustomBusinessHour.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`CustomBusinessHour.is_anchored`](api/pandas.tseries.offsets.CustomBusinessHour.is_anchored.md#pandas.tseries.offsets.CustomBusinessHour.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`CustomBusinessHour.is_on_offset`](api/pandas.tseries.offsets.CustomBusinessHour.is_on_offset.md#pandas.tseries.offsets.CustomBusinessHour.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`CustomBusinessHour.is_month_start`](api/pandas.tseries.offsets.CustomBusinessHour.is_month_start.md#pandas.tseries.offsets.CustomBusinessHour.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`CustomBusinessHour.is_month_end`](api/pandas.tseries.offsets.CustomBusinessHour.is_month_end.md#pandas.tseries.offsets.CustomBusinessHour.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`CustomBusinessHour.is_quarter_start`](api/pandas.tseries.offsets.CustomBusinessHour.is_quarter_start.md#pandas.tseries.offsets.CustomBusinessHour.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`CustomBusinessHour.is_quarter_end`](api/pandas.tseries.offsets.CustomBusinessHour.is_quarter_end.md#pandas.tseries.offsets.CustomBusinessHour.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`CustomBusinessHour.is_year_start`](api/pandas.tseries.offsets.CustomBusinessHour.is_year_start.md#pandas.tseries.offsets.CustomBusinessHour.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`CustomBusinessHour.is_year_end`](api/pandas.tseries.offsets.CustomBusinessHour.is_year_end.md#pandas.tseries.offsets.CustomBusinessHour.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## MonthEnd

| [`MonthEnd`](api/pandas.tseries.offsets.MonthEnd.md#pandas.tseries.offsets.MonthEnd) | DateOffset of one month end. |
| --- | --- |

### Properties

| [`MonthEnd.freqstr`](api/pandas.tseries.offsets.MonthEnd.freqstr.md#pandas.tseries.offsets.MonthEnd.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`MonthEnd.kwds`](api/pandas.tseries.offsets.MonthEnd.kwds.md#pandas.tseries.offsets.MonthEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`MonthEnd.name`](api/pandas.tseries.offsets.MonthEnd.name.md#pandas.tseries.offsets.MonthEnd.name) | Return a string representing the base frequency. |
| [`MonthEnd.nanos`](api/pandas.tseries.offsets.MonthEnd.nanos.md#pandas.tseries.offsets.MonthEnd.nanos) |  |
| [`MonthEnd.normalize`](api/pandas.tseries.offsets.MonthEnd.normalize.md#pandas.tseries.offsets.MonthEnd.normalize) |  |
| [`MonthEnd.rule_code`](api/pandas.tseries.offsets.MonthEnd.rule_code.md#pandas.tseries.offsets.MonthEnd.rule_code) |  |
| [`MonthEnd.n`](api/pandas.tseries.offsets.MonthEnd.n.md#pandas.tseries.offsets.MonthEnd.n) |  |

### Methods

| [`MonthEnd.copy`](api/pandas.tseries.offsets.MonthEnd.copy.md#pandas.tseries.offsets.MonthEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`MonthEnd.is_anchored`](api/pandas.tseries.offsets.MonthEnd.is_anchored.md#pandas.tseries.offsets.MonthEnd.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`MonthEnd.is_on_offset`](api/pandas.tseries.offsets.MonthEnd.is_on_offset.md#pandas.tseries.offsets.MonthEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`MonthEnd.is_month_start`](api/pandas.tseries.offsets.MonthEnd.is_month_start.md#pandas.tseries.offsets.MonthEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`MonthEnd.is_month_end`](api/pandas.tseries.offsets.MonthEnd.is_month_end.md#pandas.tseries.offsets.MonthEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`MonthEnd.is_quarter_start`](api/pandas.tseries.offsets.MonthEnd.is_quarter_start.md#pandas.tseries.offsets.MonthEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`MonthEnd.is_quarter_end`](api/pandas.tseries.offsets.MonthEnd.is_quarter_end.md#pandas.tseries.offsets.MonthEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`MonthEnd.is_year_start`](api/pandas.tseries.offsets.MonthEnd.is_year_start.md#pandas.tseries.offsets.MonthEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`MonthEnd.is_year_end`](api/pandas.tseries.offsets.MonthEnd.is_year_end.md#pandas.tseries.offsets.MonthEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## MonthBegin

| [`MonthBegin`](api/pandas.tseries.offsets.MonthBegin.md#pandas.tseries.offsets.MonthBegin) | DateOffset of one month at beginning. |
| --- | --- |

### Properties

| [`MonthBegin.freqstr`](api/pandas.tseries.offsets.MonthBegin.freqstr.md#pandas.tseries.offsets.MonthBegin.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`MonthBegin.kwds`](api/pandas.tseries.offsets.MonthBegin.kwds.md#pandas.tseries.offsets.MonthBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`MonthBegin.name`](api/pandas.tseries.offsets.MonthBegin.name.md#pandas.tseries.offsets.MonthBegin.name) | Return a string representing the base frequency. |
| [`MonthBegin.nanos`](api/pandas.tseries.offsets.MonthBegin.nanos.md#pandas.tseries.offsets.MonthBegin.nanos) |  |
| [`MonthBegin.normalize`](api/pandas.tseries.offsets.MonthBegin.normalize.md#pandas.tseries.offsets.MonthBegin.normalize) |  |
| [`MonthBegin.rule_code`](api/pandas.tseries.offsets.MonthBegin.rule_code.md#pandas.tseries.offsets.MonthBegin.rule_code) |  |
| [`MonthBegin.n`](api/pandas.tseries.offsets.MonthBegin.n.md#pandas.tseries.offsets.MonthBegin.n) |  |

### Methods

| [`MonthBegin.copy`](api/pandas.tseries.offsets.MonthBegin.copy.md#pandas.tseries.offsets.MonthBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`MonthBegin.is_anchored`](api/pandas.tseries.offsets.MonthBegin.is_anchored.md#pandas.tseries.offsets.MonthBegin.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`MonthBegin.is_on_offset`](api/pandas.tseries.offsets.MonthBegin.is_on_offset.md#pandas.tseries.offsets.MonthBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`MonthBegin.is_month_start`](api/pandas.tseries.offsets.MonthBegin.is_month_start.md#pandas.tseries.offsets.MonthBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`MonthBegin.is_month_end`](api/pandas.tseries.offsets.MonthBegin.is_month_end.md#pandas.tseries.offsets.MonthBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`MonthBegin.is_quarter_start`](api/pandas.tseries.offsets.MonthBegin.is_quarter_start.md#pandas.tseries.offsets.MonthBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`MonthBegin.is_quarter_end`](api/pandas.tseries.offsets.MonthBegin.is_quarter_end.md#pandas.tseries.offsets.MonthBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`MonthBegin.is_year_start`](api/pandas.tseries.offsets.MonthBegin.is_year_start.md#pandas.tseries.offsets.MonthBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`MonthBegin.is_year_end`](api/pandas.tseries.offsets.MonthBegin.is_year_end.md#pandas.tseries.offsets.MonthBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## BusinessMonthEnd

| [`BusinessMonthEnd`](api/pandas.tseries.offsets.BusinessMonthEnd.md#pandas.tseries.offsets.BusinessMonthEnd) | DateOffset increments between the last business day of the month. |
| --- | --- |

Alias:

| [`BMonthEnd`](api/pandas.tseries.offsets.BMonthEnd.md#pandas.tseries.offsets.BMonthEnd) | alias of [`BusinessMonthEnd`](api/pandas.tseries.offsets.BusinessMonthEnd.md#pandas.tseries.offsets.BusinessMonthEnd) |
| --- | --- |

### Properties

| [`BusinessMonthEnd.freqstr`](api/pandas.tseries.offsets.BusinessMonthEnd.freqstr.md#pandas.tseries.offsets.BusinessMonthEnd.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`BusinessMonthEnd.kwds`](api/pandas.tseries.offsets.BusinessMonthEnd.kwds.md#pandas.tseries.offsets.BusinessMonthEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`BusinessMonthEnd.name`](api/pandas.tseries.offsets.BusinessMonthEnd.name.md#pandas.tseries.offsets.BusinessMonthEnd.name) | Return a string representing the base frequency. |
| [`BusinessMonthEnd.nanos`](api/pandas.tseries.offsets.BusinessMonthEnd.nanos.md#pandas.tseries.offsets.BusinessMonthEnd.nanos) |  |
| [`BusinessMonthEnd.normalize`](api/pandas.tseries.offsets.BusinessMonthEnd.normalize.md#pandas.tseries.offsets.BusinessMonthEnd.normalize) |  |
| [`BusinessMonthEnd.rule_code`](api/pandas.tseries.offsets.BusinessMonthEnd.rule_code.md#pandas.tseries.offsets.BusinessMonthEnd.rule_code) |  |
| [`BusinessMonthEnd.n`](api/pandas.tseries.offsets.BusinessMonthEnd.n.md#pandas.tseries.offsets.BusinessMonthEnd.n) |  |

### Methods

| [`BusinessMonthEnd.copy`](api/pandas.tseries.offsets.BusinessMonthEnd.copy.md#pandas.tseries.offsets.BusinessMonthEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`BusinessMonthEnd.is_anchored`](api/pandas.tseries.offsets.BusinessMonthEnd.is_anchored.md#pandas.tseries.offsets.BusinessMonthEnd.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`BusinessMonthEnd.is_on_offset`](api/pandas.tseries.offsets.BusinessMonthEnd.is_on_offset.md#pandas.tseries.offsets.BusinessMonthEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`BusinessMonthEnd.is_month_start`](api/pandas.tseries.offsets.BusinessMonthEnd.is_month_start.md#pandas.tseries.offsets.BusinessMonthEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`BusinessMonthEnd.is_month_end`](api/pandas.tseries.offsets.BusinessMonthEnd.is_month_end.md#pandas.tseries.offsets.BusinessMonthEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`BusinessMonthEnd.is_quarter_start`](api/pandas.tseries.offsets.BusinessMonthEnd.is_quarter_start.md#pandas.tseries.offsets.BusinessMonthEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`BusinessMonthEnd.is_quarter_end`](api/pandas.tseries.offsets.BusinessMonthEnd.is_quarter_end.md#pandas.tseries.offsets.BusinessMonthEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`BusinessMonthEnd.is_year_start`](api/pandas.tseries.offsets.BusinessMonthEnd.is_year_start.md#pandas.tseries.offsets.BusinessMonthEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`BusinessMonthEnd.is_year_end`](api/pandas.tseries.offsets.BusinessMonthEnd.is_year_end.md#pandas.tseries.offsets.BusinessMonthEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## BusinessMonthBegin

| [`BusinessMonthBegin`](api/pandas.tseries.offsets.BusinessMonthBegin.md#pandas.tseries.offsets.BusinessMonthBegin) | DateOffset of one month at the first business day. |
| --- | --- |

Alias:

| [`BMonthBegin`](api/pandas.tseries.offsets.BMonthBegin.md#pandas.tseries.offsets.BMonthBegin) | alias of [`BusinessMonthBegin`](api/pandas.tseries.offsets.BusinessMonthBegin.md#pandas.tseries.offsets.BusinessMonthBegin) |
| --- | --- |

### Properties

| [`BusinessMonthBegin.freqstr`](api/pandas.tseries.offsets.BusinessMonthBegin.freqstr.md#pandas.tseries.offsets.BusinessMonthBegin.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`BusinessMonthBegin.kwds`](api/pandas.tseries.offsets.BusinessMonthBegin.kwds.md#pandas.tseries.offsets.BusinessMonthBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`BusinessMonthBegin.name`](api/pandas.tseries.offsets.BusinessMonthBegin.name.md#pandas.tseries.offsets.BusinessMonthBegin.name) | Return a string representing the base frequency. |
| [`BusinessMonthBegin.nanos`](api/pandas.tseries.offsets.BusinessMonthBegin.nanos.md#pandas.tseries.offsets.BusinessMonthBegin.nanos) |  |
| [`BusinessMonthBegin.normalize`](api/pandas.tseries.offsets.BusinessMonthBegin.normalize.md#pandas.tseries.offsets.BusinessMonthBegin.normalize) |  |
| [`BusinessMonthBegin.rule_code`](api/pandas.tseries.offsets.BusinessMonthBegin.rule_code.md#pandas.tseries.offsets.BusinessMonthBegin.rule_code) |  |
| [`BusinessMonthBegin.n`](api/pandas.tseries.offsets.BusinessMonthBegin.n.md#pandas.tseries.offsets.BusinessMonthBegin.n) |  |

### Methods

| [`BusinessMonthBegin.copy`](api/pandas.tseries.offsets.BusinessMonthBegin.copy.md#pandas.tseries.offsets.BusinessMonthBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`BusinessMonthBegin.is_anchored`](api/pandas.tseries.offsets.BusinessMonthBegin.is_anchored.md#pandas.tseries.offsets.BusinessMonthBegin.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`BusinessMonthBegin.is_on_offset`](api/pandas.tseries.offsets.BusinessMonthBegin.is_on_offset.md#pandas.tseries.offsets.BusinessMonthBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`BusinessMonthBegin.is_month_start`](api/pandas.tseries.offsets.BusinessMonthBegin.is_month_start.md#pandas.tseries.offsets.BusinessMonthBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`BusinessMonthBegin.is_month_end`](api/pandas.tseries.offsets.BusinessMonthBegin.is_month_end.md#pandas.tseries.offsets.BusinessMonthBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`BusinessMonthBegin.is_quarter_start`](api/pandas.tseries.offsets.BusinessMonthBegin.is_quarter_start.md#pandas.tseries.offsets.BusinessMonthBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`BusinessMonthBegin.is_quarter_end`](api/pandas.tseries.offsets.BusinessMonthBegin.is_quarter_end.md#pandas.tseries.offsets.BusinessMonthBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`BusinessMonthBegin.is_year_start`](api/pandas.tseries.offsets.BusinessMonthBegin.is_year_start.md#pandas.tseries.offsets.BusinessMonthBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`BusinessMonthBegin.is_year_end`](api/pandas.tseries.offsets.BusinessMonthBegin.is_year_end.md#pandas.tseries.offsets.BusinessMonthBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## CustomBusinessMonthEnd

| [`CustomBusinessMonthEnd`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.md#pandas.tseries.offsets.CustomBusinessMonthEnd) | DateOffset subclass representing custom business month(s). |
| --- | --- |

Alias:

| [`CBMonthEnd`](api/pandas.tseries.offsets.CBMonthEnd.md#pandas.tseries.offsets.CBMonthEnd) | alias of [`CustomBusinessMonthEnd`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.md#pandas.tseries.offsets.CustomBusinessMonthEnd) |
| --- | --- |

### Properties

| [`CustomBusinessMonthEnd.freqstr`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.freqstr.md#pandas.tseries.offsets.CustomBusinessMonthEnd.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`CustomBusinessMonthEnd.kwds`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.kwds.md#pandas.tseries.offsets.CustomBusinessMonthEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`CustomBusinessMonthEnd.m_offset`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.m_offset.md#pandas.tseries.offsets.CustomBusinessMonthEnd.m_offset) |  |
| [`CustomBusinessMonthEnd.name`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.name.md#pandas.tseries.offsets.CustomBusinessMonthEnd.name) | Return a string representing the base frequency. |
| [`CustomBusinessMonthEnd.nanos`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.nanos.md#pandas.tseries.offsets.CustomBusinessMonthEnd.nanos) |  |
| [`CustomBusinessMonthEnd.normalize`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.normalize.md#pandas.tseries.offsets.CustomBusinessMonthEnd.normalize) |  |
| [`CustomBusinessMonthEnd.rule_code`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.rule_code.md#pandas.tseries.offsets.CustomBusinessMonthEnd.rule_code) |  |
| [`CustomBusinessMonthEnd.n`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.n.md#pandas.tseries.offsets.CustomBusinessMonthEnd.n) |  |
| [`CustomBusinessMonthEnd.weekmask`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.weekmask.md#pandas.tseries.offsets.CustomBusinessMonthEnd.weekmask) |  |
| [`CustomBusinessMonthEnd.calendar`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.calendar.md#pandas.tseries.offsets.CustomBusinessMonthEnd.calendar) |  |
| [`CustomBusinessMonthEnd.holidays`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.holidays.md#pandas.tseries.offsets.CustomBusinessMonthEnd.holidays) |  |

### Methods

| [`CustomBusinessMonthEnd.copy`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.copy.md#pandas.tseries.offsets.CustomBusinessMonthEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`CustomBusinessMonthEnd.is_anchored`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.is_anchored.md#pandas.tseries.offsets.CustomBusinessMonthEnd.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`CustomBusinessMonthEnd.is_on_offset`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.is_on_offset.md#pandas.tseries.offsets.CustomBusinessMonthEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`CustomBusinessMonthEnd.is_month_start`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.is_month_start.md#pandas.tseries.offsets.CustomBusinessMonthEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`CustomBusinessMonthEnd.is_month_end`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.is_month_end.md#pandas.tseries.offsets.CustomBusinessMonthEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`CustomBusinessMonthEnd.is_quarter_start`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.is_quarter_start.md#pandas.tseries.offsets.CustomBusinessMonthEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`CustomBusinessMonthEnd.is_quarter_end`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.is_quarter_end.md#pandas.tseries.offsets.CustomBusinessMonthEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`CustomBusinessMonthEnd.is_year_start`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.is_year_start.md#pandas.tseries.offsets.CustomBusinessMonthEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`CustomBusinessMonthEnd.is_year_end`](api/pandas.tseries.offsets.CustomBusinessMonthEnd.is_year_end.md#pandas.tseries.offsets.CustomBusinessMonthEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## CustomBusinessMonthBegin

| [`CustomBusinessMonthBegin`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.md#pandas.tseries.offsets.CustomBusinessMonthBegin) | DateOffset subclass representing custom business month(s). |
| --- | --- |

Alias:

| [`CBMonthBegin`](api/pandas.tseries.offsets.CBMonthBegin.md#pandas.tseries.offsets.CBMonthBegin) | alias of [`CustomBusinessMonthBegin`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.md#pandas.tseries.offsets.CustomBusinessMonthBegin) |
| --- | --- |

### Properties

| [`CustomBusinessMonthBegin.freqstr`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.freqstr.md#pandas.tseries.offsets.CustomBusinessMonthBegin.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`CustomBusinessMonthBegin.kwds`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.kwds.md#pandas.tseries.offsets.CustomBusinessMonthBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`CustomBusinessMonthBegin.m_offset`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.m_offset.md#pandas.tseries.offsets.CustomBusinessMonthBegin.m_offset) |  |
| [`CustomBusinessMonthBegin.name`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.name.md#pandas.tseries.offsets.CustomBusinessMonthBegin.name) | Return a string representing the base frequency. |
| [`CustomBusinessMonthBegin.nanos`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.nanos.md#pandas.tseries.offsets.CustomBusinessMonthBegin.nanos) |  |
| [`CustomBusinessMonthBegin.normalize`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.normalize.md#pandas.tseries.offsets.CustomBusinessMonthBegin.normalize) |  |
| [`CustomBusinessMonthBegin.rule_code`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.rule_code.md#pandas.tseries.offsets.CustomBusinessMonthBegin.rule_code) |  |
| [`CustomBusinessMonthBegin.n`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.n.md#pandas.tseries.offsets.CustomBusinessMonthBegin.n) |  |
| [`CustomBusinessMonthBegin.weekmask`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.weekmask.md#pandas.tseries.offsets.CustomBusinessMonthBegin.weekmask) |  |
| [`CustomBusinessMonthBegin.calendar`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.calendar.md#pandas.tseries.offsets.CustomBusinessMonthBegin.calendar) |  |
| [`CustomBusinessMonthBegin.holidays`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.holidays.md#pandas.tseries.offsets.CustomBusinessMonthBegin.holidays) |  |

### Methods

| [`CustomBusinessMonthBegin.copy`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.copy.md#pandas.tseries.offsets.CustomBusinessMonthBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`CustomBusinessMonthBegin.is_anchored`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.is_anchored.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`CustomBusinessMonthBegin.is_on_offset`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.is_on_offset.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`CustomBusinessMonthBegin.is_month_start`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.is_month_start.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`CustomBusinessMonthBegin.is_month_end`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.is_month_end.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`CustomBusinessMonthBegin.is_quarter_start`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.is_quarter_start.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`CustomBusinessMonthBegin.is_quarter_end`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.is_quarter_end.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`CustomBusinessMonthBegin.is_year_start`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.is_year_start.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`CustomBusinessMonthBegin.is_year_end`](api/pandas.tseries.offsets.CustomBusinessMonthBegin.is_year_end.md#pandas.tseries.offsets.CustomBusinessMonthBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## SemiMonthEnd

| [`SemiMonthEnd`](api/pandas.tseries.offsets.SemiMonthEnd.md#pandas.tseries.offsets.SemiMonthEnd) | Two DateOffset's per month repeating on the last day of the month & day_of_month. |
| --- | --- |

### Properties

| [`SemiMonthEnd.freqstr`](api/pandas.tseries.offsets.SemiMonthEnd.freqstr.md#pandas.tseries.offsets.SemiMonthEnd.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`SemiMonthEnd.kwds`](api/pandas.tseries.offsets.SemiMonthEnd.kwds.md#pandas.tseries.offsets.SemiMonthEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`SemiMonthEnd.name`](api/pandas.tseries.offsets.SemiMonthEnd.name.md#pandas.tseries.offsets.SemiMonthEnd.name) | Return a string representing the base frequency. |
| [`SemiMonthEnd.nanos`](api/pandas.tseries.offsets.SemiMonthEnd.nanos.md#pandas.tseries.offsets.SemiMonthEnd.nanos) |  |
| [`SemiMonthEnd.normalize`](api/pandas.tseries.offsets.SemiMonthEnd.normalize.md#pandas.tseries.offsets.SemiMonthEnd.normalize) |  |
| [`SemiMonthEnd.rule_code`](api/pandas.tseries.offsets.SemiMonthEnd.rule_code.md#pandas.tseries.offsets.SemiMonthEnd.rule_code) |  |
| [`SemiMonthEnd.n`](api/pandas.tseries.offsets.SemiMonthEnd.n.md#pandas.tseries.offsets.SemiMonthEnd.n) |  |
| [`SemiMonthEnd.day_of_month`](api/pandas.tseries.offsets.SemiMonthEnd.day_of_month.md#pandas.tseries.offsets.SemiMonthEnd.day_of_month) |  |

### Methods

| [`SemiMonthEnd.copy`](api/pandas.tseries.offsets.SemiMonthEnd.copy.md#pandas.tseries.offsets.SemiMonthEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`SemiMonthEnd.is_anchored`](api/pandas.tseries.offsets.SemiMonthEnd.is_anchored.md#pandas.tseries.offsets.SemiMonthEnd.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`SemiMonthEnd.is_on_offset`](api/pandas.tseries.offsets.SemiMonthEnd.is_on_offset.md#pandas.tseries.offsets.SemiMonthEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`SemiMonthEnd.is_month_start`](api/pandas.tseries.offsets.SemiMonthEnd.is_month_start.md#pandas.tseries.offsets.SemiMonthEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`SemiMonthEnd.is_month_end`](api/pandas.tseries.offsets.SemiMonthEnd.is_month_end.md#pandas.tseries.offsets.SemiMonthEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`SemiMonthEnd.is_quarter_start`](api/pandas.tseries.offsets.SemiMonthEnd.is_quarter_start.md#pandas.tseries.offsets.SemiMonthEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`SemiMonthEnd.is_quarter_end`](api/pandas.tseries.offsets.SemiMonthEnd.is_quarter_end.md#pandas.tseries.offsets.SemiMonthEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`SemiMonthEnd.is_year_start`](api/pandas.tseries.offsets.SemiMonthEnd.is_year_start.md#pandas.tseries.offsets.SemiMonthEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`SemiMonthEnd.is_year_end`](api/pandas.tseries.offsets.SemiMonthEnd.is_year_end.md#pandas.tseries.offsets.SemiMonthEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## SemiMonthBegin

| [`SemiMonthBegin`](api/pandas.tseries.offsets.SemiMonthBegin.md#pandas.tseries.offsets.SemiMonthBegin) | Two DateOffset's per month repeating on the first day of the month & day_of_month. |
| --- | --- |

### Properties

| [`SemiMonthBegin.freqstr`](api/pandas.tseries.offsets.SemiMonthBegin.freqstr.md#pandas.tseries.offsets.SemiMonthBegin.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`SemiMonthBegin.kwds`](api/pandas.tseries.offsets.SemiMonthBegin.kwds.md#pandas.tseries.offsets.SemiMonthBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`SemiMonthBegin.name`](api/pandas.tseries.offsets.SemiMonthBegin.name.md#pandas.tseries.offsets.SemiMonthBegin.name) | Return a string representing the base frequency. |
| [`SemiMonthBegin.nanos`](api/pandas.tseries.offsets.SemiMonthBegin.nanos.md#pandas.tseries.offsets.SemiMonthBegin.nanos) |  |
| [`SemiMonthBegin.normalize`](api/pandas.tseries.offsets.SemiMonthBegin.normalize.md#pandas.tseries.offsets.SemiMonthBegin.normalize) |  |
| [`SemiMonthBegin.rule_code`](api/pandas.tseries.offsets.SemiMonthBegin.rule_code.md#pandas.tseries.offsets.SemiMonthBegin.rule_code) |  |
| [`SemiMonthBegin.n`](api/pandas.tseries.offsets.SemiMonthBegin.n.md#pandas.tseries.offsets.SemiMonthBegin.n) |  |
| [`SemiMonthBegin.day_of_month`](api/pandas.tseries.offsets.SemiMonthBegin.day_of_month.md#pandas.tseries.offsets.SemiMonthBegin.day_of_month) |  |

### Methods

| [`SemiMonthBegin.copy`](api/pandas.tseries.offsets.SemiMonthBegin.copy.md#pandas.tseries.offsets.SemiMonthBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`SemiMonthBegin.is_anchored`](api/pandas.tseries.offsets.SemiMonthBegin.is_anchored.md#pandas.tseries.offsets.SemiMonthBegin.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`SemiMonthBegin.is_on_offset`](api/pandas.tseries.offsets.SemiMonthBegin.is_on_offset.md#pandas.tseries.offsets.SemiMonthBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`SemiMonthBegin.is_month_start`](api/pandas.tseries.offsets.SemiMonthBegin.is_month_start.md#pandas.tseries.offsets.SemiMonthBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`SemiMonthBegin.is_month_end`](api/pandas.tseries.offsets.SemiMonthBegin.is_month_end.md#pandas.tseries.offsets.SemiMonthBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`SemiMonthBegin.is_quarter_start`](api/pandas.tseries.offsets.SemiMonthBegin.is_quarter_start.md#pandas.tseries.offsets.SemiMonthBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`SemiMonthBegin.is_quarter_end`](api/pandas.tseries.offsets.SemiMonthBegin.is_quarter_end.md#pandas.tseries.offsets.SemiMonthBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`SemiMonthBegin.is_year_start`](api/pandas.tseries.offsets.SemiMonthBegin.is_year_start.md#pandas.tseries.offsets.SemiMonthBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`SemiMonthBegin.is_year_end`](api/pandas.tseries.offsets.SemiMonthBegin.is_year_end.md#pandas.tseries.offsets.SemiMonthBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## Week

| [`Week`](api/pandas.tseries.offsets.Week.md#pandas.tseries.offsets.Week) | Weekly offset. |
| --- | --- |

### Properties

| [`Week.freqstr`](api/pandas.tseries.offsets.Week.freqstr.md#pandas.tseries.offsets.Week.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`Week.kwds`](api/pandas.tseries.offsets.Week.kwds.md#pandas.tseries.offsets.Week.kwds) | Return a dict of extra parameters for the offset. |
| [`Week.name`](api/pandas.tseries.offsets.Week.name.md#pandas.tseries.offsets.Week.name) | Return a string representing the base frequency. |
| [`Week.nanos`](api/pandas.tseries.offsets.Week.nanos.md#pandas.tseries.offsets.Week.nanos) |  |
| [`Week.normalize`](api/pandas.tseries.offsets.Week.normalize.md#pandas.tseries.offsets.Week.normalize) |  |
| [`Week.rule_code`](api/pandas.tseries.offsets.Week.rule_code.md#pandas.tseries.offsets.Week.rule_code) |  |
| [`Week.n`](api/pandas.tseries.offsets.Week.n.md#pandas.tseries.offsets.Week.n) |  |
| [`Week.weekday`](api/pandas.tseries.offsets.Week.weekday.md#pandas.tseries.offsets.Week.weekday) |  |

### Methods

| [`Week.copy`](api/pandas.tseries.offsets.Week.copy.md#pandas.tseries.offsets.Week.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`Week.is_anchored`](api/pandas.tseries.offsets.Week.is_anchored.md#pandas.tseries.offsets.Week.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`Week.is_on_offset`](api/pandas.tseries.offsets.Week.is_on_offset.md#pandas.tseries.offsets.Week.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`Week.is_month_start`](api/pandas.tseries.offsets.Week.is_month_start.md#pandas.tseries.offsets.Week.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`Week.is_month_end`](api/pandas.tseries.offsets.Week.is_month_end.md#pandas.tseries.offsets.Week.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`Week.is_quarter_start`](api/pandas.tseries.offsets.Week.is_quarter_start.md#pandas.tseries.offsets.Week.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`Week.is_quarter_end`](api/pandas.tseries.offsets.Week.is_quarter_end.md#pandas.tseries.offsets.Week.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`Week.is_year_start`](api/pandas.tseries.offsets.Week.is_year_start.md#pandas.tseries.offsets.Week.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`Week.is_year_end`](api/pandas.tseries.offsets.Week.is_year_end.md#pandas.tseries.offsets.Week.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## WeekOfMonth

| [`WeekOfMonth`](api/pandas.tseries.offsets.WeekOfMonth.md#pandas.tseries.offsets.WeekOfMonth) | Describes monthly dates like "the Tuesday of the 2nd week of each month". |
| --- | --- |

### Properties

| [`WeekOfMonth.freqstr`](api/pandas.tseries.offsets.WeekOfMonth.freqstr.md#pandas.tseries.offsets.WeekOfMonth.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`WeekOfMonth.kwds`](api/pandas.tseries.offsets.WeekOfMonth.kwds.md#pandas.tseries.offsets.WeekOfMonth.kwds) | Return a dict of extra parameters for the offset. |
| [`WeekOfMonth.name`](api/pandas.tseries.offsets.WeekOfMonth.name.md#pandas.tseries.offsets.WeekOfMonth.name) | Return a string representing the base frequency. |
| [`WeekOfMonth.nanos`](api/pandas.tseries.offsets.WeekOfMonth.nanos.md#pandas.tseries.offsets.WeekOfMonth.nanos) |  |
| [`WeekOfMonth.normalize`](api/pandas.tseries.offsets.WeekOfMonth.normalize.md#pandas.tseries.offsets.WeekOfMonth.normalize) |  |
| [`WeekOfMonth.rule_code`](api/pandas.tseries.offsets.WeekOfMonth.rule_code.md#pandas.tseries.offsets.WeekOfMonth.rule_code) |  |
| [`WeekOfMonth.n`](api/pandas.tseries.offsets.WeekOfMonth.n.md#pandas.tseries.offsets.WeekOfMonth.n) |  |
| [`WeekOfMonth.week`](api/pandas.tseries.offsets.WeekOfMonth.week.md#pandas.tseries.offsets.WeekOfMonth.week) |  |

### Methods

| [`WeekOfMonth.copy`](api/pandas.tseries.offsets.WeekOfMonth.copy.md#pandas.tseries.offsets.WeekOfMonth.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`WeekOfMonth.is_anchored`](api/pandas.tseries.offsets.WeekOfMonth.is_anchored.md#pandas.tseries.offsets.WeekOfMonth.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`WeekOfMonth.is_on_offset`](api/pandas.tseries.offsets.WeekOfMonth.is_on_offset.md#pandas.tseries.offsets.WeekOfMonth.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`WeekOfMonth.weekday`](api/pandas.tseries.offsets.WeekOfMonth.weekday.md#pandas.tseries.offsets.WeekOfMonth.weekday) |  |
| [`WeekOfMonth.is_month_start`](api/pandas.tseries.offsets.WeekOfMonth.is_month_start.md#pandas.tseries.offsets.WeekOfMonth.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`WeekOfMonth.is_month_end`](api/pandas.tseries.offsets.WeekOfMonth.is_month_end.md#pandas.tseries.offsets.WeekOfMonth.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`WeekOfMonth.is_quarter_start`](api/pandas.tseries.offsets.WeekOfMonth.is_quarter_start.md#pandas.tseries.offsets.WeekOfMonth.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`WeekOfMonth.is_quarter_end`](api/pandas.tseries.offsets.WeekOfMonth.is_quarter_end.md#pandas.tseries.offsets.WeekOfMonth.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`WeekOfMonth.is_year_start`](api/pandas.tseries.offsets.WeekOfMonth.is_year_start.md#pandas.tseries.offsets.WeekOfMonth.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`WeekOfMonth.is_year_end`](api/pandas.tseries.offsets.WeekOfMonth.is_year_end.md#pandas.tseries.offsets.WeekOfMonth.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## LastWeekOfMonth

| [`LastWeekOfMonth`](api/pandas.tseries.offsets.LastWeekOfMonth.md#pandas.tseries.offsets.LastWeekOfMonth) | Describes monthly dates in last week of month. |
| --- | --- |

### Properties

| [`LastWeekOfMonth.freqstr`](api/pandas.tseries.offsets.LastWeekOfMonth.freqstr.md#pandas.tseries.offsets.LastWeekOfMonth.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`LastWeekOfMonth.kwds`](api/pandas.tseries.offsets.LastWeekOfMonth.kwds.md#pandas.tseries.offsets.LastWeekOfMonth.kwds) | Return a dict of extra parameters for the offset. |
| [`LastWeekOfMonth.name`](api/pandas.tseries.offsets.LastWeekOfMonth.name.md#pandas.tseries.offsets.LastWeekOfMonth.name) | Return a string representing the base frequency. |
| [`LastWeekOfMonth.nanos`](api/pandas.tseries.offsets.LastWeekOfMonth.nanos.md#pandas.tseries.offsets.LastWeekOfMonth.nanos) |  |
| [`LastWeekOfMonth.normalize`](api/pandas.tseries.offsets.LastWeekOfMonth.normalize.md#pandas.tseries.offsets.LastWeekOfMonth.normalize) |  |
| [`LastWeekOfMonth.rule_code`](api/pandas.tseries.offsets.LastWeekOfMonth.rule_code.md#pandas.tseries.offsets.LastWeekOfMonth.rule_code) |  |
| [`LastWeekOfMonth.n`](api/pandas.tseries.offsets.LastWeekOfMonth.n.md#pandas.tseries.offsets.LastWeekOfMonth.n) |  |
| [`LastWeekOfMonth.weekday`](api/pandas.tseries.offsets.LastWeekOfMonth.weekday.md#pandas.tseries.offsets.LastWeekOfMonth.weekday) |  |
| [`LastWeekOfMonth.week`](api/pandas.tseries.offsets.LastWeekOfMonth.week.md#pandas.tseries.offsets.LastWeekOfMonth.week) |  |

### Methods

| [`LastWeekOfMonth.copy`](api/pandas.tseries.offsets.LastWeekOfMonth.copy.md#pandas.tseries.offsets.LastWeekOfMonth.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`LastWeekOfMonth.is_anchored`](api/pandas.tseries.offsets.LastWeekOfMonth.is_anchored.md#pandas.tseries.offsets.LastWeekOfMonth.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`LastWeekOfMonth.is_on_offset`](api/pandas.tseries.offsets.LastWeekOfMonth.is_on_offset.md#pandas.tseries.offsets.LastWeekOfMonth.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`LastWeekOfMonth.is_month_start`](api/pandas.tseries.offsets.LastWeekOfMonth.is_month_start.md#pandas.tseries.offsets.LastWeekOfMonth.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`LastWeekOfMonth.is_month_end`](api/pandas.tseries.offsets.LastWeekOfMonth.is_month_end.md#pandas.tseries.offsets.LastWeekOfMonth.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`LastWeekOfMonth.is_quarter_start`](api/pandas.tseries.offsets.LastWeekOfMonth.is_quarter_start.md#pandas.tseries.offsets.LastWeekOfMonth.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`LastWeekOfMonth.is_quarter_end`](api/pandas.tseries.offsets.LastWeekOfMonth.is_quarter_end.md#pandas.tseries.offsets.LastWeekOfMonth.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`LastWeekOfMonth.is_year_start`](api/pandas.tseries.offsets.LastWeekOfMonth.is_year_start.md#pandas.tseries.offsets.LastWeekOfMonth.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`LastWeekOfMonth.is_year_end`](api/pandas.tseries.offsets.LastWeekOfMonth.is_year_end.md#pandas.tseries.offsets.LastWeekOfMonth.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## BQuarterEnd

| [`BQuarterEnd`](api/pandas.tseries.offsets.BQuarterEnd.md#pandas.tseries.offsets.BQuarterEnd) | DateOffset increments between the last business day of each Quarter. |
| --- | --- |

### Properties

| [`BQuarterEnd.freqstr`](api/pandas.tseries.offsets.BQuarterEnd.freqstr.md#pandas.tseries.offsets.BQuarterEnd.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`BQuarterEnd.kwds`](api/pandas.tseries.offsets.BQuarterEnd.kwds.md#pandas.tseries.offsets.BQuarterEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`BQuarterEnd.name`](api/pandas.tseries.offsets.BQuarterEnd.name.md#pandas.tseries.offsets.BQuarterEnd.name) | Return a string representing the base frequency. |
| [`BQuarterEnd.nanos`](api/pandas.tseries.offsets.BQuarterEnd.nanos.md#pandas.tseries.offsets.BQuarterEnd.nanos) |  |
| [`BQuarterEnd.normalize`](api/pandas.tseries.offsets.BQuarterEnd.normalize.md#pandas.tseries.offsets.BQuarterEnd.normalize) |  |
| [`BQuarterEnd.rule_code`](api/pandas.tseries.offsets.BQuarterEnd.rule_code.md#pandas.tseries.offsets.BQuarterEnd.rule_code) |  |
| [`BQuarterEnd.n`](api/pandas.tseries.offsets.BQuarterEnd.n.md#pandas.tseries.offsets.BQuarterEnd.n) |  |
| [`BQuarterEnd.startingMonth`](api/pandas.tseries.offsets.BQuarterEnd.startingMonth.md#pandas.tseries.offsets.BQuarterEnd.startingMonth) |  |

### Methods

| [`BQuarterEnd.copy`](api/pandas.tseries.offsets.BQuarterEnd.copy.md#pandas.tseries.offsets.BQuarterEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`BQuarterEnd.is_anchored`](api/pandas.tseries.offsets.BQuarterEnd.is_anchored.md#pandas.tseries.offsets.BQuarterEnd.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`BQuarterEnd.is_on_offset`](api/pandas.tseries.offsets.BQuarterEnd.is_on_offset.md#pandas.tseries.offsets.BQuarterEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`BQuarterEnd.is_month_start`](api/pandas.tseries.offsets.BQuarterEnd.is_month_start.md#pandas.tseries.offsets.BQuarterEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`BQuarterEnd.is_month_end`](api/pandas.tseries.offsets.BQuarterEnd.is_month_end.md#pandas.tseries.offsets.BQuarterEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`BQuarterEnd.is_quarter_start`](api/pandas.tseries.offsets.BQuarterEnd.is_quarter_start.md#pandas.tseries.offsets.BQuarterEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`BQuarterEnd.is_quarter_end`](api/pandas.tseries.offsets.BQuarterEnd.is_quarter_end.md#pandas.tseries.offsets.BQuarterEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`BQuarterEnd.is_year_start`](api/pandas.tseries.offsets.BQuarterEnd.is_year_start.md#pandas.tseries.offsets.BQuarterEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`BQuarterEnd.is_year_end`](api/pandas.tseries.offsets.BQuarterEnd.is_year_end.md#pandas.tseries.offsets.BQuarterEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## BQuarterBegin

| [`BQuarterBegin`](api/pandas.tseries.offsets.BQuarterBegin.md#pandas.tseries.offsets.BQuarterBegin) | DateOffset increments between the first business day of each Quarter. |
| --- | --- |

### Properties

| [`BQuarterBegin.freqstr`](api/pandas.tseries.offsets.BQuarterBegin.freqstr.md#pandas.tseries.offsets.BQuarterBegin.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`BQuarterBegin.kwds`](api/pandas.tseries.offsets.BQuarterBegin.kwds.md#pandas.tseries.offsets.BQuarterBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`BQuarterBegin.name`](api/pandas.tseries.offsets.BQuarterBegin.name.md#pandas.tseries.offsets.BQuarterBegin.name) | Return a string representing the base frequency. |
| [`BQuarterBegin.nanos`](api/pandas.tseries.offsets.BQuarterBegin.nanos.md#pandas.tseries.offsets.BQuarterBegin.nanos) |  |
| [`BQuarterBegin.normalize`](api/pandas.tseries.offsets.BQuarterBegin.normalize.md#pandas.tseries.offsets.BQuarterBegin.normalize) |  |
| [`BQuarterBegin.rule_code`](api/pandas.tseries.offsets.BQuarterBegin.rule_code.md#pandas.tseries.offsets.BQuarterBegin.rule_code) |  |
| [`BQuarterBegin.n`](api/pandas.tseries.offsets.BQuarterBegin.n.md#pandas.tseries.offsets.BQuarterBegin.n) |  |
| [`BQuarterBegin.startingMonth`](api/pandas.tseries.offsets.BQuarterBegin.startingMonth.md#pandas.tseries.offsets.BQuarterBegin.startingMonth) |  |

### Methods

| [`BQuarterBegin.copy`](api/pandas.tseries.offsets.BQuarterBegin.copy.md#pandas.tseries.offsets.BQuarterBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`BQuarterBegin.is_anchored`](api/pandas.tseries.offsets.BQuarterBegin.is_anchored.md#pandas.tseries.offsets.BQuarterBegin.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`BQuarterBegin.is_on_offset`](api/pandas.tseries.offsets.BQuarterBegin.is_on_offset.md#pandas.tseries.offsets.BQuarterBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`BQuarterBegin.is_month_start`](api/pandas.tseries.offsets.BQuarterBegin.is_month_start.md#pandas.tseries.offsets.BQuarterBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`BQuarterBegin.is_month_end`](api/pandas.tseries.offsets.BQuarterBegin.is_month_end.md#pandas.tseries.offsets.BQuarterBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`BQuarterBegin.is_quarter_start`](api/pandas.tseries.offsets.BQuarterBegin.is_quarter_start.md#pandas.tseries.offsets.BQuarterBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`BQuarterBegin.is_quarter_end`](api/pandas.tseries.offsets.BQuarterBegin.is_quarter_end.md#pandas.tseries.offsets.BQuarterBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`BQuarterBegin.is_year_start`](api/pandas.tseries.offsets.BQuarterBegin.is_year_start.md#pandas.tseries.offsets.BQuarterBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`BQuarterBegin.is_year_end`](api/pandas.tseries.offsets.BQuarterBegin.is_year_end.md#pandas.tseries.offsets.BQuarterBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## QuarterEnd

| [`QuarterEnd`](api/pandas.tseries.offsets.QuarterEnd.md#pandas.tseries.offsets.QuarterEnd) | DateOffset increments between Quarter end dates. |
| --- | --- |

### Properties

| [`QuarterEnd.freqstr`](api/pandas.tseries.offsets.QuarterEnd.freqstr.md#pandas.tseries.offsets.QuarterEnd.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`QuarterEnd.kwds`](api/pandas.tseries.offsets.QuarterEnd.kwds.md#pandas.tseries.offsets.QuarterEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`QuarterEnd.name`](api/pandas.tseries.offsets.QuarterEnd.name.md#pandas.tseries.offsets.QuarterEnd.name) | Return a string representing the base frequency. |
| [`QuarterEnd.nanos`](api/pandas.tseries.offsets.QuarterEnd.nanos.md#pandas.tseries.offsets.QuarterEnd.nanos) |  |
| [`QuarterEnd.normalize`](api/pandas.tseries.offsets.QuarterEnd.normalize.md#pandas.tseries.offsets.QuarterEnd.normalize) |  |
| [`QuarterEnd.rule_code`](api/pandas.tseries.offsets.QuarterEnd.rule_code.md#pandas.tseries.offsets.QuarterEnd.rule_code) |  |
| [`QuarterEnd.n`](api/pandas.tseries.offsets.QuarterEnd.n.md#pandas.tseries.offsets.QuarterEnd.n) |  |
| [`QuarterEnd.startingMonth`](api/pandas.tseries.offsets.QuarterEnd.startingMonth.md#pandas.tseries.offsets.QuarterEnd.startingMonth) |  |

### Methods

| [`QuarterEnd.copy`](api/pandas.tseries.offsets.QuarterEnd.copy.md#pandas.tseries.offsets.QuarterEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`QuarterEnd.is_anchored`](api/pandas.tseries.offsets.QuarterEnd.is_anchored.md#pandas.tseries.offsets.QuarterEnd.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`QuarterEnd.is_on_offset`](api/pandas.tseries.offsets.QuarterEnd.is_on_offset.md#pandas.tseries.offsets.QuarterEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`QuarterEnd.is_month_start`](api/pandas.tseries.offsets.QuarterEnd.is_month_start.md#pandas.tseries.offsets.QuarterEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`QuarterEnd.is_month_end`](api/pandas.tseries.offsets.QuarterEnd.is_month_end.md#pandas.tseries.offsets.QuarterEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`QuarterEnd.is_quarter_start`](api/pandas.tseries.offsets.QuarterEnd.is_quarter_start.md#pandas.tseries.offsets.QuarterEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`QuarterEnd.is_quarter_end`](api/pandas.tseries.offsets.QuarterEnd.is_quarter_end.md#pandas.tseries.offsets.QuarterEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`QuarterEnd.is_year_start`](api/pandas.tseries.offsets.QuarterEnd.is_year_start.md#pandas.tseries.offsets.QuarterEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`QuarterEnd.is_year_end`](api/pandas.tseries.offsets.QuarterEnd.is_year_end.md#pandas.tseries.offsets.QuarterEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## QuarterBegin

| [`QuarterBegin`](api/pandas.tseries.offsets.QuarterBegin.md#pandas.tseries.offsets.QuarterBegin) | DateOffset increments between Quarter start dates. |
| --- | --- |

### Properties

| [`QuarterBegin.freqstr`](api/pandas.tseries.offsets.QuarterBegin.freqstr.md#pandas.tseries.offsets.QuarterBegin.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`QuarterBegin.kwds`](api/pandas.tseries.offsets.QuarterBegin.kwds.md#pandas.tseries.offsets.QuarterBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`QuarterBegin.name`](api/pandas.tseries.offsets.QuarterBegin.name.md#pandas.tseries.offsets.QuarterBegin.name) | Return a string representing the base frequency. |
| [`QuarterBegin.nanos`](api/pandas.tseries.offsets.QuarterBegin.nanos.md#pandas.tseries.offsets.QuarterBegin.nanos) |  |
| [`QuarterBegin.normalize`](api/pandas.tseries.offsets.QuarterBegin.normalize.md#pandas.tseries.offsets.QuarterBegin.normalize) |  |
| [`QuarterBegin.rule_code`](api/pandas.tseries.offsets.QuarterBegin.rule_code.md#pandas.tseries.offsets.QuarterBegin.rule_code) |  |
| [`QuarterBegin.n`](api/pandas.tseries.offsets.QuarterBegin.n.md#pandas.tseries.offsets.QuarterBegin.n) |  |
| [`QuarterBegin.startingMonth`](api/pandas.tseries.offsets.QuarterBegin.startingMonth.md#pandas.tseries.offsets.QuarterBegin.startingMonth) |  |

### Methods

| [`QuarterBegin.copy`](api/pandas.tseries.offsets.QuarterBegin.copy.md#pandas.tseries.offsets.QuarterBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`QuarterBegin.is_anchored`](api/pandas.tseries.offsets.QuarterBegin.is_anchored.md#pandas.tseries.offsets.QuarterBegin.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`QuarterBegin.is_on_offset`](api/pandas.tseries.offsets.QuarterBegin.is_on_offset.md#pandas.tseries.offsets.QuarterBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`QuarterBegin.is_month_start`](api/pandas.tseries.offsets.QuarterBegin.is_month_start.md#pandas.tseries.offsets.QuarterBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`QuarterBegin.is_month_end`](api/pandas.tseries.offsets.QuarterBegin.is_month_end.md#pandas.tseries.offsets.QuarterBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`QuarterBegin.is_quarter_start`](api/pandas.tseries.offsets.QuarterBegin.is_quarter_start.md#pandas.tseries.offsets.QuarterBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`QuarterBegin.is_quarter_end`](api/pandas.tseries.offsets.QuarterBegin.is_quarter_end.md#pandas.tseries.offsets.QuarterBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`QuarterBegin.is_year_start`](api/pandas.tseries.offsets.QuarterBegin.is_year_start.md#pandas.tseries.offsets.QuarterBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`QuarterBegin.is_year_end`](api/pandas.tseries.offsets.QuarterBegin.is_year_end.md#pandas.tseries.offsets.QuarterBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## BYearEnd

| [`BYearEnd`](api/pandas.tseries.offsets.BYearEnd.md#pandas.tseries.offsets.BYearEnd) | DateOffset increments between the last business day of the year. |
| --- | --- |

### Properties

| [`BYearEnd.freqstr`](api/pandas.tseries.offsets.BYearEnd.freqstr.md#pandas.tseries.offsets.BYearEnd.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`BYearEnd.kwds`](api/pandas.tseries.offsets.BYearEnd.kwds.md#pandas.tseries.offsets.BYearEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`BYearEnd.name`](api/pandas.tseries.offsets.BYearEnd.name.md#pandas.tseries.offsets.BYearEnd.name) | Return a string representing the base frequency. |
| [`BYearEnd.nanos`](api/pandas.tseries.offsets.BYearEnd.nanos.md#pandas.tseries.offsets.BYearEnd.nanos) |  |
| [`BYearEnd.normalize`](api/pandas.tseries.offsets.BYearEnd.normalize.md#pandas.tseries.offsets.BYearEnd.normalize) |  |
| [`BYearEnd.rule_code`](api/pandas.tseries.offsets.BYearEnd.rule_code.md#pandas.tseries.offsets.BYearEnd.rule_code) |  |
| [`BYearEnd.n`](api/pandas.tseries.offsets.BYearEnd.n.md#pandas.tseries.offsets.BYearEnd.n) |  |
| [`BYearEnd.month`](api/pandas.tseries.offsets.BYearEnd.month.md#pandas.tseries.offsets.BYearEnd.month) |  |

### Methods

| [`BYearEnd.copy`](api/pandas.tseries.offsets.BYearEnd.copy.md#pandas.tseries.offsets.BYearEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`BYearEnd.is_anchored`](api/pandas.tseries.offsets.BYearEnd.is_anchored.md#pandas.tseries.offsets.BYearEnd.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`BYearEnd.is_on_offset`](api/pandas.tseries.offsets.BYearEnd.is_on_offset.md#pandas.tseries.offsets.BYearEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`BYearEnd.is_month_start`](api/pandas.tseries.offsets.BYearEnd.is_month_start.md#pandas.tseries.offsets.BYearEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`BYearEnd.is_month_end`](api/pandas.tseries.offsets.BYearEnd.is_month_end.md#pandas.tseries.offsets.BYearEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`BYearEnd.is_quarter_start`](api/pandas.tseries.offsets.BYearEnd.is_quarter_start.md#pandas.tseries.offsets.BYearEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`BYearEnd.is_quarter_end`](api/pandas.tseries.offsets.BYearEnd.is_quarter_end.md#pandas.tseries.offsets.BYearEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`BYearEnd.is_year_start`](api/pandas.tseries.offsets.BYearEnd.is_year_start.md#pandas.tseries.offsets.BYearEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`BYearEnd.is_year_end`](api/pandas.tseries.offsets.BYearEnd.is_year_end.md#pandas.tseries.offsets.BYearEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## BYearBegin

| [`BYearBegin`](api/pandas.tseries.offsets.BYearBegin.md#pandas.tseries.offsets.BYearBegin) | DateOffset increments between the first business day of the year. |
| --- | --- |

### Properties

| [`BYearBegin.freqstr`](api/pandas.tseries.offsets.BYearBegin.freqstr.md#pandas.tseries.offsets.BYearBegin.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`BYearBegin.kwds`](api/pandas.tseries.offsets.BYearBegin.kwds.md#pandas.tseries.offsets.BYearBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`BYearBegin.name`](api/pandas.tseries.offsets.BYearBegin.name.md#pandas.tseries.offsets.BYearBegin.name) | Return a string representing the base frequency. |
| [`BYearBegin.nanos`](api/pandas.tseries.offsets.BYearBegin.nanos.md#pandas.tseries.offsets.BYearBegin.nanos) |  |
| [`BYearBegin.normalize`](api/pandas.tseries.offsets.BYearBegin.normalize.md#pandas.tseries.offsets.BYearBegin.normalize) |  |
| [`BYearBegin.rule_code`](api/pandas.tseries.offsets.BYearBegin.rule_code.md#pandas.tseries.offsets.BYearBegin.rule_code) |  |
| [`BYearBegin.n`](api/pandas.tseries.offsets.BYearBegin.n.md#pandas.tseries.offsets.BYearBegin.n) |  |
| [`BYearBegin.month`](api/pandas.tseries.offsets.BYearBegin.month.md#pandas.tseries.offsets.BYearBegin.month) |  |

### Methods

| [`BYearBegin.copy`](api/pandas.tseries.offsets.BYearBegin.copy.md#pandas.tseries.offsets.BYearBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`BYearBegin.is_anchored`](api/pandas.tseries.offsets.BYearBegin.is_anchored.md#pandas.tseries.offsets.BYearBegin.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`BYearBegin.is_on_offset`](api/pandas.tseries.offsets.BYearBegin.is_on_offset.md#pandas.tseries.offsets.BYearBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`BYearBegin.is_month_start`](api/pandas.tseries.offsets.BYearBegin.is_month_start.md#pandas.tseries.offsets.BYearBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`BYearBegin.is_month_end`](api/pandas.tseries.offsets.BYearBegin.is_month_end.md#pandas.tseries.offsets.BYearBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`BYearBegin.is_quarter_start`](api/pandas.tseries.offsets.BYearBegin.is_quarter_start.md#pandas.tseries.offsets.BYearBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`BYearBegin.is_quarter_end`](api/pandas.tseries.offsets.BYearBegin.is_quarter_end.md#pandas.tseries.offsets.BYearBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`BYearBegin.is_year_start`](api/pandas.tseries.offsets.BYearBegin.is_year_start.md#pandas.tseries.offsets.BYearBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`BYearBegin.is_year_end`](api/pandas.tseries.offsets.BYearBegin.is_year_end.md#pandas.tseries.offsets.BYearBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## YearEnd

| [`YearEnd`](api/pandas.tseries.offsets.YearEnd.md#pandas.tseries.offsets.YearEnd) | DateOffset increments between calendar year end dates. |
| --- | --- |

### Properties

| [`YearEnd.freqstr`](api/pandas.tseries.offsets.YearEnd.freqstr.md#pandas.tseries.offsets.YearEnd.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`YearEnd.kwds`](api/pandas.tseries.offsets.YearEnd.kwds.md#pandas.tseries.offsets.YearEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`YearEnd.name`](api/pandas.tseries.offsets.YearEnd.name.md#pandas.tseries.offsets.YearEnd.name) | Return a string representing the base frequency. |
| [`YearEnd.nanos`](api/pandas.tseries.offsets.YearEnd.nanos.md#pandas.tseries.offsets.YearEnd.nanos) |  |
| [`YearEnd.normalize`](api/pandas.tseries.offsets.YearEnd.normalize.md#pandas.tseries.offsets.YearEnd.normalize) |  |
| [`YearEnd.rule_code`](api/pandas.tseries.offsets.YearEnd.rule_code.md#pandas.tseries.offsets.YearEnd.rule_code) |  |
| [`YearEnd.n`](api/pandas.tseries.offsets.YearEnd.n.md#pandas.tseries.offsets.YearEnd.n) |  |
| [`YearEnd.month`](api/pandas.tseries.offsets.YearEnd.month.md#pandas.tseries.offsets.YearEnd.month) |  |

### Methods

| [`YearEnd.copy`](api/pandas.tseries.offsets.YearEnd.copy.md#pandas.tseries.offsets.YearEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`YearEnd.is_anchored`](api/pandas.tseries.offsets.YearEnd.is_anchored.md#pandas.tseries.offsets.YearEnd.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`YearEnd.is_on_offset`](api/pandas.tseries.offsets.YearEnd.is_on_offset.md#pandas.tseries.offsets.YearEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`YearEnd.is_month_start`](api/pandas.tseries.offsets.YearEnd.is_month_start.md#pandas.tseries.offsets.YearEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`YearEnd.is_month_end`](api/pandas.tseries.offsets.YearEnd.is_month_end.md#pandas.tseries.offsets.YearEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`YearEnd.is_quarter_start`](api/pandas.tseries.offsets.YearEnd.is_quarter_start.md#pandas.tseries.offsets.YearEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`YearEnd.is_quarter_end`](api/pandas.tseries.offsets.YearEnd.is_quarter_end.md#pandas.tseries.offsets.YearEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`YearEnd.is_year_start`](api/pandas.tseries.offsets.YearEnd.is_year_start.md#pandas.tseries.offsets.YearEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`YearEnd.is_year_end`](api/pandas.tseries.offsets.YearEnd.is_year_end.md#pandas.tseries.offsets.YearEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## YearBegin

| [`YearBegin`](api/pandas.tseries.offsets.YearBegin.md#pandas.tseries.offsets.YearBegin) | DateOffset increments between calendar year begin dates. |
| --- | --- |

### Properties

| [`YearBegin.freqstr`](api/pandas.tseries.offsets.YearBegin.freqstr.md#pandas.tseries.offsets.YearBegin.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`YearBegin.kwds`](api/pandas.tseries.offsets.YearBegin.kwds.md#pandas.tseries.offsets.YearBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`YearBegin.name`](api/pandas.tseries.offsets.YearBegin.name.md#pandas.tseries.offsets.YearBegin.name) | Return a string representing the base frequency. |
| [`YearBegin.nanos`](api/pandas.tseries.offsets.YearBegin.nanos.md#pandas.tseries.offsets.YearBegin.nanos) |  |
| [`YearBegin.normalize`](api/pandas.tseries.offsets.YearBegin.normalize.md#pandas.tseries.offsets.YearBegin.normalize) |  |
| [`YearBegin.rule_code`](api/pandas.tseries.offsets.YearBegin.rule_code.md#pandas.tseries.offsets.YearBegin.rule_code) |  |
| [`YearBegin.n`](api/pandas.tseries.offsets.YearBegin.n.md#pandas.tseries.offsets.YearBegin.n) |  |
| [`YearBegin.month`](api/pandas.tseries.offsets.YearBegin.month.md#pandas.tseries.offsets.YearBegin.month) |  |

### Methods

| [`YearBegin.copy`](api/pandas.tseries.offsets.YearBegin.copy.md#pandas.tseries.offsets.YearBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`YearBegin.is_anchored`](api/pandas.tseries.offsets.YearBegin.is_anchored.md#pandas.tseries.offsets.YearBegin.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`YearBegin.is_on_offset`](api/pandas.tseries.offsets.YearBegin.is_on_offset.md#pandas.tseries.offsets.YearBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`YearBegin.is_month_start`](api/pandas.tseries.offsets.YearBegin.is_month_start.md#pandas.tseries.offsets.YearBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`YearBegin.is_month_end`](api/pandas.tseries.offsets.YearBegin.is_month_end.md#pandas.tseries.offsets.YearBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`YearBegin.is_quarter_start`](api/pandas.tseries.offsets.YearBegin.is_quarter_start.md#pandas.tseries.offsets.YearBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`YearBegin.is_quarter_end`](api/pandas.tseries.offsets.YearBegin.is_quarter_end.md#pandas.tseries.offsets.YearBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`YearBegin.is_year_start`](api/pandas.tseries.offsets.YearBegin.is_year_start.md#pandas.tseries.offsets.YearBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`YearBegin.is_year_end`](api/pandas.tseries.offsets.YearBegin.is_year_end.md#pandas.tseries.offsets.YearBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## FY5253

| [`FY5253`](api/pandas.tseries.offsets.FY5253.md#pandas.tseries.offsets.FY5253) | Describes 52-53 week fiscal year. |
| --- | --- |

### Properties

| [`FY5253.freqstr`](api/pandas.tseries.offsets.FY5253.freqstr.md#pandas.tseries.offsets.FY5253.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`FY5253.kwds`](api/pandas.tseries.offsets.FY5253.kwds.md#pandas.tseries.offsets.FY5253.kwds) | Return a dict of extra parameters for the offset. |
| [`FY5253.name`](api/pandas.tseries.offsets.FY5253.name.md#pandas.tseries.offsets.FY5253.name) | Return a string representing the base frequency. |
| [`FY5253.nanos`](api/pandas.tseries.offsets.FY5253.nanos.md#pandas.tseries.offsets.FY5253.nanos) |  |
| [`FY5253.normalize`](api/pandas.tseries.offsets.FY5253.normalize.md#pandas.tseries.offsets.FY5253.normalize) |  |
| [`FY5253.rule_code`](api/pandas.tseries.offsets.FY5253.rule_code.md#pandas.tseries.offsets.FY5253.rule_code) |  |
| [`FY5253.n`](api/pandas.tseries.offsets.FY5253.n.md#pandas.tseries.offsets.FY5253.n) |  |
| [`FY5253.startingMonth`](api/pandas.tseries.offsets.FY5253.startingMonth.md#pandas.tseries.offsets.FY5253.startingMonth) |  |
| [`FY5253.variation`](api/pandas.tseries.offsets.FY5253.variation.md#pandas.tseries.offsets.FY5253.variation) |  |
| [`FY5253.weekday`](api/pandas.tseries.offsets.FY5253.weekday.md#pandas.tseries.offsets.FY5253.weekday) |  |

### Methods

| [`FY5253.copy`](api/pandas.tseries.offsets.FY5253.copy.md#pandas.tseries.offsets.FY5253.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`FY5253.get_rule_code_suffix`](api/pandas.tseries.offsets.FY5253.get_rule_code_suffix.md#pandas.tseries.offsets.FY5253.get_rule_code_suffix)() |  |
| [`FY5253.get_year_end`](api/pandas.tseries.offsets.FY5253.get_year_end.md#pandas.tseries.offsets.FY5253.get_year_end)(dt) |  |
| [`FY5253.is_anchored`](api/pandas.tseries.offsets.FY5253.is_anchored.md#pandas.tseries.offsets.FY5253.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`FY5253.is_on_offset`](api/pandas.tseries.offsets.FY5253.is_on_offset.md#pandas.tseries.offsets.FY5253.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`FY5253.is_month_start`](api/pandas.tseries.offsets.FY5253.is_month_start.md#pandas.tseries.offsets.FY5253.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`FY5253.is_month_end`](api/pandas.tseries.offsets.FY5253.is_month_end.md#pandas.tseries.offsets.FY5253.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`FY5253.is_quarter_start`](api/pandas.tseries.offsets.FY5253.is_quarter_start.md#pandas.tseries.offsets.FY5253.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`FY5253.is_quarter_end`](api/pandas.tseries.offsets.FY5253.is_quarter_end.md#pandas.tseries.offsets.FY5253.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`FY5253.is_year_start`](api/pandas.tseries.offsets.FY5253.is_year_start.md#pandas.tseries.offsets.FY5253.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`FY5253.is_year_end`](api/pandas.tseries.offsets.FY5253.is_year_end.md#pandas.tseries.offsets.FY5253.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## FY5253Quarter

| [`FY5253Quarter`](api/pandas.tseries.offsets.FY5253Quarter.md#pandas.tseries.offsets.FY5253Quarter) | DateOffset increments between business quarter dates for 52-53 week fiscal year. |
| --- | --- |

### Properties

| [`FY5253Quarter.freqstr`](api/pandas.tseries.offsets.FY5253Quarter.freqstr.md#pandas.tseries.offsets.FY5253Quarter.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`FY5253Quarter.kwds`](api/pandas.tseries.offsets.FY5253Quarter.kwds.md#pandas.tseries.offsets.FY5253Quarter.kwds) | Return a dict of extra parameters for the offset. |
| [`FY5253Quarter.name`](api/pandas.tseries.offsets.FY5253Quarter.name.md#pandas.tseries.offsets.FY5253Quarter.name) | Return a string representing the base frequency. |
| [`FY5253Quarter.nanos`](api/pandas.tseries.offsets.FY5253Quarter.nanos.md#pandas.tseries.offsets.FY5253Quarter.nanos) |  |
| [`FY5253Quarter.normalize`](api/pandas.tseries.offsets.FY5253Quarter.normalize.md#pandas.tseries.offsets.FY5253Quarter.normalize) |  |
| [`FY5253Quarter.rule_code`](api/pandas.tseries.offsets.FY5253Quarter.rule_code.md#pandas.tseries.offsets.FY5253Quarter.rule_code) |  |
| [`FY5253Quarter.n`](api/pandas.tseries.offsets.FY5253Quarter.n.md#pandas.tseries.offsets.FY5253Quarter.n) |  |
| [`FY5253Quarter.qtr_with_extra_week`](api/pandas.tseries.offsets.FY5253Quarter.qtr_with_extra_week.md#pandas.tseries.offsets.FY5253Quarter.qtr_with_extra_week) |  |
| [`FY5253Quarter.startingMonth`](api/pandas.tseries.offsets.FY5253Quarter.startingMonth.md#pandas.tseries.offsets.FY5253Quarter.startingMonth) |  |
| [`FY5253Quarter.variation`](api/pandas.tseries.offsets.FY5253Quarter.variation.md#pandas.tseries.offsets.FY5253Quarter.variation) |  |
| [`FY5253Quarter.weekday`](api/pandas.tseries.offsets.FY5253Quarter.weekday.md#pandas.tseries.offsets.FY5253Quarter.weekday) |  |

### Methods

| [`FY5253Quarter.copy`](api/pandas.tseries.offsets.FY5253Quarter.copy.md#pandas.tseries.offsets.FY5253Quarter.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`FY5253Quarter.get_rule_code_suffix`](api/pandas.tseries.offsets.FY5253Quarter.get_rule_code_suffix.md#pandas.tseries.offsets.FY5253Quarter.get_rule_code_suffix)() |  |
| [`FY5253Quarter.get_weeks`](api/pandas.tseries.offsets.FY5253Quarter.get_weeks.md#pandas.tseries.offsets.FY5253Quarter.get_weeks)(dt) |  |
| [`FY5253Quarter.is_anchored`](api/pandas.tseries.offsets.FY5253Quarter.is_anchored.md#pandas.tseries.offsets.FY5253Quarter.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`FY5253Quarter.is_on_offset`](api/pandas.tseries.offsets.FY5253Quarter.is_on_offset.md#pandas.tseries.offsets.FY5253Quarter.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`FY5253Quarter.year_has_extra_week`](api/pandas.tseries.offsets.FY5253Quarter.year_has_extra_week.md#pandas.tseries.offsets.FY5253Quarter.year_has_extra_week)(dt) |  |
| [`FY5253Quarter.is_month_start`](api/pandas.tseries.offsets.FY5253Quarter.is_month_start.md#pandas.tseries.offsets.FY5253Quarter.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`FY5253Quarter.is_month_end`](api/pandas.tseries.offsets.FY5253Quarter.is_month_end.md#pandas.tseries.offsets.FY5253Quarter.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`FY5253Quarter.is_quarter_start`](api/pandas.tseries.offsets.FY5253Quarter.is_quarter_start.md#pandas.tseries.offsets.FY5253Quarter.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`FY5253Quarter.is_quarter_end`](api/pandas.tseries.offsets.FY5253Quarter.is_quarter_end.md#pandas.tseries.offsets.FY5253Quarter.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`FY5253Quarter.is_year_start`](api/pandas.tseries.offsets.FY5253Quarter.is_year_start.md#pandas.tseries.offsets.FY5253Quarter.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`FY5253Quarter.is_year_end`](api/pandas.tseries.offsets.FY5253Quarter.is_year_end.md#pandas.tseries.offsets.FY5253Quarter.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## Easter

| [`Easter`](api/pandas.tseries.offsets.Easter.md#pandas.tseries.offsets.Easter) | DateOffset for the Easter holiday using logic defined in dateutil. |
| --- | --- |

### Properties

| [`Easter.freqstr`](api/pandas.tseries.offsets.Easter.freqstr.md#pandas.tseries.offsets.Easter.freqstr) | Return a string representing the frequency. |
| --- | --- |
| [`Easter.kwds`](api/pandas.tseries.offsets.Easter.kwds.md#pandas.tseries.offsets.Easter.kwds) | Return a dict of extra parameters for the offset. |
| [`Easter.name`](api/pandas.tseries.offsets.Easter.name.md#pandas.tseries.offsets.Easter.name) | Return a string representing the base frequency. |
| [`Easter.nanos`](api/pandas.tseries.offsets.Easter.nanos.md#pandas.tseries.offsets.Easter.nanos) |  |
| [`Easter.normalize`](api/pandas.tseries.offsets.Easter.normalize.md#pandas.tseries.offsets.Easter.normalize) |  |
| [`Easter.rule_code`](api/pandas.tseries.offsets.Easter.rule_code.md#pandas.tseries.offsets.Easter.rule_code) |  |
| [`Easter.n`](api/pandas.tseries.offsets.Easter.n.md#pandas.tseries.offsets.Easter.n) |  |

### Methods

| [`Easter.copy`](api/pandas.tseries.offsets.Easter.copy.md#pandas.tseries.offsets.Easter.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`Easter.is_anchored`](api/pandas.tseries.offsets.Easter.is_anchored.md#pandas.tseries.offsets.Easter.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`Easter.is_on_offset`](api/pandas.tseries.offsets.Easter.is_on_offset.md#pandas.tseries.offsets.Easter.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`Easter.is_month_start`](api/pandas.tseries.offsets.Easter.is_month_start.md#pandas.tseries.offsets.Easter.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`Easter.is_month_end`](api/pandas.tseries.offsets.Easter.is_month_end.md#pandas.tseries.offsets.Easter.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`Easter.is_quarter_start`](api/pandas.tseries.offsets.Easter.is_quarter_start.md#pandas.tseries.offsets.Easter.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`Easter.is_quarter_end`](api/pandas.tseries.offsets.Easter.is_quarter_end.md#pandas.tseries.offsets.Easter.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`Easter.is_year_start`](api/pandas.tseries.offsets.Easter.is_year_start.md#pandas.tseries.offsets.Easter.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`Easter.is_year_end`](api/pandas.tseries.offsets.Easter.is_year_end.md#pandas.tseries.offsets.Easter.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## Tick

| [`Tick`](api/pandas.tseries.offsets.Tick.md#pandas.tseries.offsets.Tick) |  |
| --- | --- |

### Properties

| [`Tick.delta`](api/pandas.tseries.offsets.Tick.delta.md#pandas.tseries.offsets.Tick.delta) |  |
| --- | --- |
| [`Tick.freqstr`](api/pandas.tseries.offsets.Tick.freqstr.md#pandas.tseries.offsets.Tick.freqstr) | Return a string representing the frequency. |
| [`Tick.kwds`](api/pandas.tseries.offsets.Tick.kwds.md#pandas.tseries.offsets.Tick.kwds) | Return a dict of extra parameters for the offset. |
| [`Tick.name`](api/pandas.tseries.offsets.Tick.name.md#pandas.tseries.offsets.Tick.name) | Return a string representing the base frequency. |
| [`Tick.nanos`](api/pandas.tseries.offsets.Tick.nanos.md#pandas.tseries.offsets.Tick.nanos) | Return an integer of the total number of nanoseconds. |
| [`Tick.normalize`](api/pandas.tseries.offsets.Tick.normalize.md#pandas.tseries.offsets.Tick.normalize) |  |
| [`Tick.rule_code`](api/pandas.tseries.offsets.Tick.rule_code.md#pandas.tseries.offsets.Tick.rule_code) |  |
| [`Tick.n`](api/pandas.tseries.offsets.Tick.n.md#pandas.tseries.offsets.Tick.n) |  |

### Methods

| [`Tick.copy`](api/pandas.tseries.offsets.Tick.copy.md#pandas.tseries.offsets.Tick.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`Tick.is_anchored`](api/pandas.tseries.offsets.Tick.is_anchored.md#pandas.tseries.offsets.Tick.is_anchored)() | (DEPRECATED) Return False. |
| [`Tick.is_on_offset`](api/pandas.tseries.offsets.Tick.is_on_offset.md#pandas.tseries.offsets.Tick.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`Tick.is_month_start`](api/pandas.tseries.offsets.Tick.is_month_start.md#pandas.tseries.offsets.Tick.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`Tick.is_month_end`](api/pandas.tseries.offsets.Tick.is_month_end.md#pandas.tseries.offsets.Tick.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`Tick.is_quarter_start`](api/pandas.tseries.offsets.Tick.is_quarter_start.md#pandas.tseries.offsets.Tick.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`Tick.is_quarter_end`](api/pandas.tseries.offsets.Tick.is_quarter_end.md#pandas.tseries.offsets.Tick.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`Tick.is_year_start`](api/pandas.tseries.offsets.Tick.is_year_start.md#pandas.tseries.offsets.Tick.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`Tick.is_year_end`](api/pandas.tseries.offsets.Tick.is_year_end.md#pandas.tseries.offsets.Tick.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## Day

| [`Day`](api/pandas.tseries.offsets.Day.md#pandas.tseries.offsets.Day) | Offset `n` days. |
| --- | --- |

### Properties

| [`Day.delta`](api/pandas.tseries.offsets.Day.delta.md#pandas.tseries.offsets.Day.delta) |  |
| --- | --- |
| [`Day.freqstr`](api/pandas.tseries.offsets.Day.freqstr.md#pandas.tseries.offsets.Day.freqstr) | Return a string representing the frequency. |
| [`Day.kwds`](api/pandas.tseries.offsets.Day.kwds.md#pandas.tseries.offsets.Day.kwds) | Return a dict of extra parameters for the offset. |
| [`Day.name`](api/pandas.tseries.offsets.Day.name.md#pandas.tseries.offsets.Day.name) | Return a string representing the base frequency. |
| [`Day.nanos`](api/pandas.tseries.offsets.Day.nanos.md#pandas.tseries.offsets.Day.nanos) | Return an integer of the total number of nanoseconds. |
| [`Day.normalize`](api/pandas.tseries.offsets.Day.normalize.md#pandas.tseries.offsets.Day.normalize) |  |
| [`Day.rule_code`](api/pandas.tseries.offsets.Day.rule_code.md#pandas.tseries.offsets.Day.rule_code) |  |
| [`Day.n`](api/pandas.tseries.offsets.Day.n.md#pandas.tseries.offsets.Day.n) |  |

### Methods

| [`Day.copy`](api/pandas.tseries.offsets.Day.copy.md#pandas.tseries.offsets.Day.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`Day.is_anchored`](api/pandas.tseries.offsets.Day.is_anchored.md#pandas.tseries.offsets.Day.is_anchored)() | (DEPRECATED) Return False. |
| [`Day.is_on_offset`](api/pandas.tseries.offsets.Day.is_on_offset.md#pandas.tseries.offsets.Day.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`Day.is_month_start`](api/pandas.tseries.offsets.Day.is_month_start.md#pandas.tseries.offsets.Day.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`Day.is_month_end`](api/pandas.tseries.offsets.Day.is_month_end.md#pandas.tseries.offsets.Day.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`Day.is_quarter_start`](api/pandas.tseries.offsets.Day.is_quarter_start.md#pandas.tseries.offsets.Day.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`Day.is_quarter_end`](api/pandas.tseries.offsets.Day.is_quarter_end.md#pandas.tseries.offsets.Day.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`Day.is_year_start`](api/pandas.tseries.offsets.Day.is_year_start.md#pandas.tseries.offsets.Day.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`Day.is_year_end`](api/pandas.tseries.offsets.Day.is_year_end.md#pandas.tseries.offsets.Day.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## Hour

| [`Hour`](api/pandas.tseries.offsets.Hour.md#pandas.tseries.offsets.Hour) | Offset `n` hours. |
| --- | --- |

### Properties

| [`Hour.delta`](api/pandas.tseries.offsets.Hour.delta.md#pandas.tseries.offsets.Hour.delta) |  |
| --- | --- |
| [`Hour.freqstr`](api/pandas.tseries.offsets.Hour.freqstr.md#pandas.tseries.offsets.Hour.freqstr) | Return a string representing the frequency. |
| [`Hour.kwds`](api/pandas.tseries.offsets.Hour.kwds.md#pandas.tseries.offsets.Hour.kwds) | Return a dict of extra parameters for the offset. |
| [`Hour.name`](api/pandas.tseries.offsets.Hour.name.md#pandas.tseries.offsets.Hour.name) | Return a string representing the base frequency. |
| [`Hour.nanos`](api/pandas.tseries.offsets.Hour.nanos.md#pandas.tseries.offsets.Hour.nanos) | Return an integer of the total number of nanoseconds. |
| [`Hour.normalize`](api/pandas.tseries.offsets.Hour.normalize.md#pandas.tseries.offsets.Hour.normalize) |  |
| [`Hour.rule_code`](api/pandas.tseries.offsets.Hour.rule_code.md#pandas.tseries.offsets.Hour.rule_code) |  |
| [`Hour.n`](api/pandas.tseries.offsets.Hour.n.md#pandas.tseries.offsets.Hour.n) |  |

### Methods

| [`Hour.copy`](api/pandas.tseries.offsets.Hour.copy.md#pandas.tseries.offsets.Hour.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`Hour.is_anchored`](api/pandas.tseries.offsets.Hour.is_anchored.md#pandas.tseries.offsets.Hour.is_anchored)() | (DEPRECATED) Return False. |
| [`Hour.is_on_offset`](api/pandas.tseries.offsets.Hour.is_on_offset.md#pandas.tseries.offsets.Hour.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`Hour.is_month_start`](api/pandas.tseries.offsets.Hour.is_month_start.md#pandas.tseries.offsets.Hour.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`Hour.is_month_end`](api/pandas.tseries.offsets.Hour.is_month_end.md#pandas.tseries.offsets.Hour.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`Hour.is_quarter_start`](api/pandas.tseries.offsets.Hour.is_quarter_start.md#pandas.tseries.offsets.Hour.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`Hour.is_quarter_end`](api/pandas.tseries.offsets.Hour.is_quarter_end.md#pandas.tseries.offsets.Hour.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`Hour.is_year_start`](api/pandas.tseries.offsets.Hour.is_year_start.md#pandas.tseries.offsets.Hour.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`Hour.is_year_end`](api/pandas.tseries.offsets.Hour.is_year_end.md#pandas.tseries.offsets.Hour.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## Minute

| [`Minute`](api/pandas.tseries.offsets.Minute.md#pandas.tseries.offsets.Minute) | Offset `n` minutes. |
| --- | --- |

### Properties

| [`Minute.delta`](api/pandas.tseries.offsets.Minute.delta.md#pandas.tseries.offsets.Minute.delta) |  |
| --- | --- |
| [`Minute.freqstr`](api/pandas.tseries.offsets.Minute.freqstr.md#pandas.tseries.offsets.Minute.freqstr) | Return a string representing the frequency. |
| [`Minute.kwds`](api/pandas.tseries.offsets.Minute.kwds.md#pandas.tseries.offsets.Minute.kwds) | Return a dict of extra parameters for the offset. |
| [`Minute.name`](api/pandas.tseries.offsets.Minute.name.md#pandas.tseries.offsets.Minute.name) | Return a string representing the base frequency. |
| [`Minute.nanos`](api/pandas.tseries.offsets.Minute.nanos.md#pandas.tseries.offsets.Minute.nanos) | Return an integer of the total number of nanoseconds. |
| [`Minute.normalize`](api/pandas.tseries.offsets.Minute.normalize.md#pandas.tseries.offsets.Minute.normalize) |  |
| [`Minute.rule_code`](api/pandas.tseries.offsets.Minute.rule_code.md#pandas.tseries.offsets.Minute.rule_code) |  |
| [`Minute.n`](api/pandas.tseries.offsets.Minute.n.md#pandas.tseries.offsets.Minute.n) |  |

### Methods

| [`Minute.copy`](api/pandas.tseries.offsets.Minute.copy.md#pandas.tseries.offsets.Minute.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`Minute.is_anchored`](api/pandas.tseries.offsets.Minute.is_anchored.md#pandas.tseries.offsets.Minute.is_anchored)() | (DEPRECATED) Return False. |
| [`Minute.is_on_offset`](api/pandas.tseries.offsets.Minute.is_on_offset.md#pandas.tseries.offsets.Minute.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`Minute.is_month_start`](api/pandas.tseries.offsets.Minute.is_month_start.md#pandas.tseries.offsets.Minute.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`Minute.is_month_end`](api/pandas.tseries.offsets.Minute.is_month_end.md#pandas.tseries.offsets.Minute.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`Minute.is_quarter_start`](api/pandas.tseries.offsets.Minute.is_quarter_start.md#pandas.tseries.offsets.Minute.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`Minute.is_quarter_end`](api/pandas.tseries.offsets.Minute.is_quarter_end.md#pandas.tseries.offsets.Minute.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`Minute.is_year_start`](api/pandas.tseries.offsets.Minute.is_year_start.md#pandas.tseries.offsets.Minute.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`Minute.is_year_end`](api/pandas.tseries.offsets.Minute.is_year_end.md#pandas.tseries.offsets.Minute.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## Second

| [`Second`](api/pandas.tseries.offsets.Second.md#pandas.tseries.offsets.Second) | Offset `n` seconds. |
| --- | --- |

### Properties

| [`Second.delta`](api/pandas.tseries.offsets.Second.delta.md#pandas.tseries.offsets.Second.delta) |  |
| --- | --- |
| [`Second.freqstr`](api/pandas.tseries.offsets.Second.freqstr.md#pandas.tseries.offsets.Second.freqstr) | Return a string representing the frequency. |
| [`Second.kwds`](api/pandas.tseries.offsets.Second.kwds.md#pandas.tseries.offsets.Second.kwds) | Return a dict of extra parameters for the offset. |
| [`Second.name`](api/pandas.tseries.offsets.Second.name.md#pandas.tseries.offsets.Second.name) | Return a string representing the base frequency. |
| [`Second.nanos`](api/pandas.tseries.offsets.Second.nanos.md#pandas.tseries.offsets.Second.nanos) | Return an integer of the total number of nanoseconds. |
| [`Second.normalize`](api/pandas.tseries.offsets.Second.normalize.md#pandas.tseries.offsets.Second.normalize) |  |
| [`Second.rule_code`](api/pandas.tseries.offsets.Second.rule_code.md#pandas.tseries.offsets.Second.rule_code) |  |
| [`Second.n`](api/pandas.tseries.offsets.Second.n.md#pandas.tseries.offsets.Second.n) |  |

### Methods

| [`Second.copy`](api/pandas.tseries.offsets.Second.copy.md#pandas.tseries.offsets.Second.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`Second.is_anchored`](api/pandas.tseries.offsets.Second.is_anchored.md#pandas.tseries.offsets.Second.is_anchored)() | (DEPRECATED) Return False. |
| [`Second.is_on_offset`](api/pandas.tseries.offsets.Second.is_on_offset.md#pandas.tseries.offsets.Second.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`Second.is_month_start`](api/pandas.tseries.offsets.Second.is_month_start.md#pandas.tseries.offsets.Second.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`Second.is_month_end`](api/pandas.tseries.offsets.Second.is_month_end.md#pandas.tseries.offsets.Second.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`Second.is_quarter_start`](api/pandas.tseries.offsets.Second.is_quarter_start.md#pandas.tseries.offsets.Second.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`Second.is_quarter_end`](api/pandas.tseries.offsets.Second.is_quarter_end.md#pandas.tseries.offsets.Second.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`Second.is_year_start`](api/pandas.tseries.offsets.Second.is_year_start.md#pandas.tseries.offsets.Second.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`Second.is_year_end`](api/pandas.tseries.offsets.Second.is_year_end.md#pandas.tseries.offsets.Second.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## Milli

| [`Milli`](api/pandas.tseries.offsets.Milli.md#pandas.tseries.offsets.Milli) | Offset `n` milliseconds. |
| --- | --- |

### Properties

| [`Milli.delta`](api/pandas.tseries.offsets.Milli.delta.md#pandas.tseries.offsets.Milli.delta) |  |
| --- | --- |
| [`Milli.freqstr`](api/pandas.tseries.offsets.Milli.freqstr.md#pandas.tseries.offsets.Milli.freqstr) | Return a string representing the frequency. |
| [`Milli.kwds`](api/pandas.tseries.offsets.Milli.kwds.md#pandas.tseries.offsets.Milli.kwds) | Return a dict of extra parameters for the offset. |
| [`Milli.name`](api/pandas.tseries.offsets.Milli.name.md#pandas.tseries.offsets.Milli.name) | Return a string representing the base frequency. |
| [`Milli.nanos`](api/pandas.tseries.offsets.Milli.nanos.md#pandas.tseries.offsets.Milli.nanos) | Return an integer of the total number of nanoseconds. |
| [`Milli.normalize`](api/pandas.tseries.offsets.Milli.normalize.md#pandas.tseries.offsets.Milli.normalize) |  |
| [`Milli.rule_code`](api/pandas.tseries.offsets.Milli.rule_code.md#pandas.tseries.offsets.Milli.rule_code) |  |
| [`Milli.n`](api/pandas.tseries.offsets.Milli.n.md#pandas.tseries.offsets.Milli.n) |  |

### Methods

| [`Milli.copy`](api/pandas.tseries.offsets.Milli.copy.md#pandas.tseries.offsets.Milli.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`Milli.is_anchored`](api/pandas.tseries.offsets.Milli.is_anchored.md#pandas.tseries.offsets.Milli.is_anchored)() | (DEPRECATED) Return False. |
| [`Milli.is_on_offset`](api/pandas.tseries.offsets.Milli.is_on_offset.md#pandas.tseries.offsets.Milli.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`Milli.is_month_start`](api/pandas.tseries.offsets.Milli.is_month_start.md#pandas.tseries.offsets.Milli.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`Milli.is_month_end`](api/pandas.tseries.offsets.Milli.is_month_end.md#pandas.tseries.offsets.Milli.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`Milli.is_quarter_start`](api/pandas.tseries.offsets.Milli.is_quarter_start.md#pandas.tseries.offsets.Milli.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`Milli.is_quarter_end`](api/pandas.tseries.offsets.Milli.is_quarter_end.md#pandas.tseries.offsets.Milli.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`Milli.is_year_start`](api/pandas.tseries.offsets.Milli.is_year_start.md#pandas.tseries.offsets.Milli.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`Milli.is_year_end`](api/pandas.tseries.offsets.Milli.is_year_end.md#pandas.tseries.offsets.Milli.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## Micro

| [`Micro`](api/pandas.tseries.offsets.Micro.md#pandas.tseries.offsets.Micro) | Offset `n` microseconds. |
| --- | --- |

### Properties

| [`Micro.delta`](api/pandas.tseries.offsets.Micro.delta.md#pandas.tseries.offsets.Micro.delta) |  |
| --- | --- |
| [`Micro.freqstr`](api/pandas.tseries.offsets.Micro.freqstr.md#pandas.tseries.offsets.Micro.freqstr) | Return a string representing the frequency. |
| [`Micro.kwds`](api/pandas.tseries.offsets.Micro.kwds.md#pandas.tseries.offsets.Micro.kwds) | Return a dict of extra parameters for the offset. |
| [`Micro.name`](api/pandas.tseries.offsets.Micro.name.md#pandas.tseries.offsets.Micro.name) | Return a string representing the base frequency. |
| [`Micro.nanos`](api/pandas.tseries.offsets.Micro.nanos.md#pandas.tseries.offsets.Micro.nanos) | Return an integer of the total number of nanoseconds. |
| [`Micro.normalize`](api/pandas.tseries.offsets.Micro.normalize.md#pandas.tseries.offsets.Micro.normalize) |  |
| [`Micro.rule_code`](api/pandas.tseries.offsets.Micro.rule_code.md#pandas.tseries.offsets.Micro.rule_code) |  |
| [`Micro.n`](api/pandas.tseries.offsets.Micro.n.md#pandas.tseries.offsets.Micro.n) |  |

### Methods

| [`Micro.copy`](api/pandas.tseries.offsets.Micro.copy.md#pandas.tseries.offsets.Micro.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`Micro.is_anchored`](api/pandas.tseries.offsets.Micro.is_anchored.md#pandas.tseries.offsets.Micro.is_anchored)() | (DEPRECATED) Return False. |
| [`Micro.is_on_offset`](api/pandas.tseries.offsets.Micro.is_on_offset.md#pandas.tseries.offsets.Micro.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`Micro.is_month_start`](api/pandas.tseries.offsets.Micro.is_month_start.md#pandas.tseries.offsets.Micro.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`Micro.is_month_end`](api/pandas.tseries.offsets.Micro.is_month_end.md#pandas.tseries.offsets.Micro.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`Micro.is_quarter_start`](api/pandas.tseries.offsets.Micro.is_quarter_start.md#pandas.tseries.offsets.Micro.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`Micro.is_quarter_end`](api/pandas.tseries.offsets.Micro.is_quarter_end.md#pandas.tseries.offsets.Micro.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`Micro.is_year_start`](api/pandas.tseries.offsets.Micro.is_year_start.md#pandas.tseries.offsets.Micro.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`Micro.is_year_end`](api/pandas.tseries.offsets.Micro.is_year_end.md#pandas.tseries.offsets.Micro.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

## Nano

| [`Nano`](api/pandas.tseries.offsets.Nano.md#pandas.tseries.offsets.Nano) | Offset `n` nanoseconds. |
| --- | --- |

### Properties

| [`Nano.delta`](api/pandas.tseries.offsets.Nano.delta.md#pandas.tseries.offsets.Nano.delta) |  |
| --- | --- |
| [`Nano.freqstr`](api/pandas.tseries.offsets.Nano.freqstr.md#pandas.tseries.offsets.Nano.freqstr) | Return a string representing the frequency. |
| [`Nano.kwds`](api/pandas.tseries.offsets.Nano.kwds.md#pandas.tseries.offsets.Nano.kwds) | Return a dict of extra parameters for the offset. |
| [`Nano.name`](api/pandas.tseries.offsets.Nano.name.md#pandas.tseries.offsets.Nano.name) | Return a string representing the base frequency. |
| [`Nano.nanos`](api/pandas.tseries.offsets.Nano.nanos.md#pandas.tseries.offsets.Nano.nanos) | Return an integer of the total number of nanoseconds. |
| [`Nano.normalize`](api/pandas.tseries.offsets.Nano.normalize.md#pandas.tseries.offsets.Nano.normalize) |  |
| [`Nano.rule_code`](api/pandas.tseries.offsets.Nano.rule_code.md#pandas.tseries.offsets.Nano.rule_code) |  |
| [`Nano.n`](api/pandas.tseries.offsets.Nano.n.md#pandas.tseries.offsets.Nano.n) |  |

### Methods

| [`Nano.copy`](api/pandas.tseries.offsets.Nano.copy.md#pandas.tseries.offsets.Nano.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`Nano.is_anchored`](api/pandas.tseries.offsets.Nano.is_anchored.md#pandas.tseries.offsets.Nano.is_anchored)() | (DEPRECATED) Return False. |
| [`Nano.is_on_offset`](api/pandas.tseries.offsets.Nano.is_on_offset.md#pandas.tseries.offsets.Nano.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`Nano.is_month_start`](api/pandas.tseries.offsets.Nano.is_month_start.md#pandas.tseries.offsets.Nano.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`Nano.is_month_end`](api/pandas.tseries.offsets.Nano.is_month_end.md#pandas.tseries.offsets.Nano.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`Nano.is_quarter_start`](api/pandas.tseries.offsets.Nano.is_quarter_start.md#pandas.tseries.offsets.Nano.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`Nano.is_quarter_end`](api/pandas.tseries.offsets.Nano.is_quarter_end.md#pandas.tseries.offsets.Nano.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`Nano.is_year_start`](api/pandas.tseries.offsets.Nano.is_year_start.md#pandas.tseries.offsets.Nano.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| [`Nano.is_year_end`](api/pandas.tseries.offsets.Nano.is_year_end.md#pandas.tseries.offsets.Nano.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |

# Frequencies

| [`to_offset`](api/pandas.tseries.frequencies.to_offset.md#pandas.tseries.frequencies.to_offset)(freq\[, is_period\]) | Return DateOffset object from string or datetime.timedelta object. |
| --- | --- |
