[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period.asfreq

# pandas.Period.asfreq

## `Period.asfreq(freq, how='E')`

Convert Period to desired frequency, at the start or end of the interval.

**Parameters:**

**freq** : str, BaseOffset

The desired frequency. If passing a *str*, it needs to be a valid [period alias](../../user_guide/timeseries.md#timeseries-period-aliases).

**how** : {‘E’, ‘S’, ‘end’, ‘start’}, default ‘end’

Start or end of the timespan.

**Returns:**

**resampled** : Period

**Examples**

```python
>>> period = pd.Period('2023-1-1', freq='D')
>>> period.asfreq('h')
Period('2023-01-01 23:00', 'h')
```
