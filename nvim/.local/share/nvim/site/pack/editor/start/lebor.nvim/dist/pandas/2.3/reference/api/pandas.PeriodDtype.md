[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.PeriodDtype

# pandas.PeriodDtype

## `class pandas.PeriodDtype(freq)`

An ExtensionDtype for Period data.

**This is not an actual numpy dtype**, but a duck type.

**Parameters:**

**freq** : str or DateOffset

The frequency of this PeriodDtype.

**Attributes**

| [`freq`](pandas.PeriodDtype.freq.md#pandas.PeriodDtype.freq) | The frequency object of this PeriodDtype. |
| --- | --- |

**Methods**

| **None** |  |
| --- | --- |

**Examples**

```python
>>> pd.PeriodDtype(freq='D')
period[D]
```

```python
>>> pd.PeriodDtype(freq=pd.offsets.MonthEnd())
period[M]
```
