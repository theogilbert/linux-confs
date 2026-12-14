[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.IntervalDtype

# pandas.IntervalDtype

## `class pandas.IntervalDtype(subtype=None, closed=None)`

An ExtensionDtype for Interval data.

**This is not an actual numpy dtype**, but a duck type.

**Parameters:**

**subtype** : str, np.dtype

The dtype of the Interval bounds.

**Attributes**

| [`subtype`](pandas.IntervalDtype.subtype.md#pandas.IntervalDtype.subtype) | The dtype of the Interval bounds. |
| --- | --- |

**Methods**

| **None** |  |
| --- | --- |

**Examples**

```python
>>> pd.IntervalDtype(subtype='int64', closed='both')
interval[int64, both]
```
