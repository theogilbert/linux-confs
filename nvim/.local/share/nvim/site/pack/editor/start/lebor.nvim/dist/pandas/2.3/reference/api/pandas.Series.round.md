[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.round

# pandas.Series.round

## `Series.round(decimals=0, *args, **kwargs)`

Round each value in a Series to the given number of decimals.

**Parameters:**

**decimals** : int, default 0

Number of decimal places to round to. If decimals is negative, it specifies the number of positions to the left of the decimal point.

**\*args, \*\*kwargs**

Additional arguments and keywords have no effect but might be accepted for compatibility with NumPy.

**Returns:**

**Series**

Rounded values of the Series.

> **See also**
>
> **[`numpy.around`](https://numpy.org/doc/stable/reference/generated/numpy.around.html#numpy.around)**
>
> Round values of an np.array.
>
> **[`DataFrame.round`](pandas.DataFrame.round.md#pandas.DataFrame.round)**
>
> Round values of a DataFrame.

**Examples**

```python
>>> s = pd.Series([0.1, 1.3, 2.7])
>>> s.round()
0    0.0
1    1.0
2    3.0
dtype: float64
```
