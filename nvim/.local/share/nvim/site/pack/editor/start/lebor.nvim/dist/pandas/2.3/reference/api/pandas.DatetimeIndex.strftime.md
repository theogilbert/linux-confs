[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.DatetimeIndex](pandas.DatetimeIndex.md) » pandas.DatetimeIndex.strftime

# pandas.DatetimeIndex.strftime

## `DatetimeIndex.strftime(date_format)`

Convert to Index using specified date_format.

Return an Index of formatted strings specified by date_format, which supports the same string format as the python standard library. Details of the string format can be found in [python string format doc](https://docs.python.org/3/library/datetime.html#strftime-and-strptime-behavior).

Formats supported by the C *strftime* API but not by the python string format doc (such as *“%R”*, *“%r”*) are not officially supported and should be preferably replaced with their supported equivalents (such as *“%H:%M”*, *“%I:%M:%S %p”*).

Note that *PeriodIndex* support additional directives, detailed in *Period.strftime*.

**Parameters:**

**date_format** : str

Date format string (e.g. “%Y-%m-%d”).

**Returns:**

**ndarray\[object\]**

NumPy ndarray of formatted strings.

> **See also**
>
> **[`to_datetime`](pandas.to_datetime.md#pandas.to_datetime)**
>
> Convert the given argument to datetime.
>
> **[`DatetimeIndex.normalize`](pandas.DatetimeIndex.normalize.md#pandas.DatetimeIndex.normalize)**
>
> Return DatetimeIndex with times to midnight.
>
> **[`DatetimeIndex.round`](pandas.DatetimeIndex.round.md#pandas.DatetimeIndex.round)**
>
> Round the DatetimeIndex to the specified freq.
>
> **[`DatetimeIndex.floor`](pandas.DatetimeIndex.floor.md#pandas.DatetimeIndex.floor)**
>
> Floor the DatetimeIndex to the specified freq.
>
> **[`Timestamp.strftime`](pandas.Timestamp.strftime.md#pandas.Timestamp.strftime)**
>
> Format a single Timestamp.
>
> **[`Period.strftime`](pandas.Period.strftime.md#pandas.Period.strftime)**
>
> Format a single Period.

**Examples**

```python
>>> rng = pd.date_range(pd.Timestamp("2018-03-10 09:00"),
...                     periods=3, freq='s')
>>> rng.strftime('%B %d, %Y, %r')
Index(['March 10, 2018, 09:00:00 AM', 'March 10, 2018, 09:00:01 AM',
       'March 10, 2018, 09:00:02 AM'],
      dtype='object')
```
