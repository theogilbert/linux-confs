[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.at_time

# pandas.DataFrame.at_time

## `DataFrame.at_time(time, asof=False, axis=None)`

Select values at particular time of day (e.g., 9:30AM).

**Parameters:**

**time** : datetime.time or str

The values to select.

**axis** : {0 or ‘index’, 1 or ‘columns’}, default 0

For *Series* this parameter is unused and defaults to 0.

**Returns:**

**Series or DataFrame**

**Raises:**

**TypeError**

If the index is not a [`DatetimeIndex`](pandas.DatetimeIndex.md#pandas.DatetimeIndex)

> **See also**
>
> **[`between_time`](pandas.DataFrame.between_time.md#pandas.DataFrame.between_time)**
>
> Select values between particular times of the day.
>
> **[`first`](pandas.DataFrame.first.md#pandas.DataFrame.first)**
>
> Select initial periods of time series based on a date offset.
>
> **[`last`](pandas.DataFrame.last.md#pandas.DataFrame.last)**
>
> Select final periods of time series based on a date offset.
>
> **[`DatetimeIndex.indexer_at_time`](pandas.DatetimeIndex.indexer_at_time.md#pandas.DatetimeIndex.indexer_at_time)**
>
> Get just the index locations for values at particular time of the day.

**Examples**

```python
>>> i = pd.date_range('2018-04-09', periods=4, freq='12h')
>>> ts = pd.DataFrame({'A': [1, 2, 3, 4]}, index=i)
>>> ts
                     A
2018-04-09 00:00:00  1
2018-04-09 12:00:00  2
2018-04-10 00:00:00  3
2018-04-10 12:00:00  4
```

```python
>>> ts.at_time('12:00')
                     A
2018-04-09 12:00:00  2
2018-04-10 12:00:00  4
```
