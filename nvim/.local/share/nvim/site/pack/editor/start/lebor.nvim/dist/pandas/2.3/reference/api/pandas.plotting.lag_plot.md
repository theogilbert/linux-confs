[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Plotting](../plotting.md) » pandas.plotting.lag_plot

# pandas.plotting.lag_plot

## `pandas.plotting.lag_plot(series, lag=1, ax=None, **kwds)`

Lag plot for time series.

**Parameters:**

**series** : Series

The time series to visualize.

**lag** : int, default 1

Lag length of the scatter plot.

**ax** : Matplotlib axis object, optional

The matplotlib axis object to use.

**\*\*kwds**

Matplotlib scatter method keyword arguments.

**Returns:**

**matplotlib.axes.Axes**

**Examples**

Lag plots are most commonly used to look for patterns in time series data.

Given the following time series

```python
>>> np.random.seed(5)
>>> x = np.cumsum(np.random.normal(loc=1, scale=5, size=50))
>>> s = pd.Series(x)
>>> s.plot()
```

A lag plot with `lag=1` returns

```python
>>> pd.plotting.lag_plot(s, lag=1)
<Axes: xlabel='y(t)', ylabel='y(t + 1)'>
```
