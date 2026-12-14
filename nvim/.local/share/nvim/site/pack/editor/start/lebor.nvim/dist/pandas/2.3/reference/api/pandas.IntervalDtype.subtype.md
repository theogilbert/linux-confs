[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » [pandas.IntervalDtype](pandas.IntervalDtype.md) » pandas.IntervalDtype.subtype

# pandas.IntervalDtype.subtype

## `property IntervalDtype.subtype`

The dtype of the Interval bounds.

**Examples**

```python
>>> dtype = pd.IntervalDtype(subtype='int64', closed='both')
>>> dtype.subtype
dtype('int64')
```
